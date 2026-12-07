package org.lamisplus.modules.report.repository.queries;

public class ARTSummaryQuery {

    public static final String SUMMARY_ART_QUERY = "WITH\n" +
            "params AS (\n" +
            "  SELECT\n" +
            "    DATE '2026-01-01' AS period_start,    DATE '2026-01-31' AS period_end,       -- main reporting month\n" +
            "    CURRENT_DATE      AS as_of_date,                                              -- original used CURRENT_DATE; consider = period_end\n" +
            "    DATE '2026-01-01' AS iit_start,       DATE '2026-10-31' AS iit_end,           -- ART-5\n" +
            "    DATE '2026-10-01' AS status_start,    DATE '2026-10-31' AS status_end,        -- ART-6/7/8\n" +
            "    DATE '2025-01-01' AS tb_cohort_start, DATE '2026-12-31' AS tb_cohort_end      -- ART-12/13\n" +
            "),\n" +
            "\n" +
            "base AS MATERIALIZED (\n" +
            "  SELECT\n" +
            "    r.uniquepersonuuid, r.gender, r.age_group, r.age_years, r.is_kp, r.kp_typology_id,\n" +
            "    r.careentry, r.currentstatus, r.currentstatusdate, r.currentregimenline, r.monthsofarvrefill,\n" +
            "    r.artstartdate, r.dateenrolled, r.currentviralload, r.dateofcurrentviralload,\n" +
            "    r.tbstatus, r.dateoftbscreened, r.specimensentdate, r.dateoftbpositiveresult, r.tbtreatmentstartdateraw,\n" +
            "    r.pharmacytptstartdateraw, r.pharm_6h_start_date, r.pharm_3hp_start_date, r.pharm_3rh_start_date,\n" +
            "    r.tptcompletiondateraw, r.tptcompletionstatusraw,\n" +
            "    r.pharmacytpteverreceiveddateraw, r.pharm_6h_any_date, r.pharm_3hp_any_date, r.pharm_3rh_any_date,\n" +
            "    r.visit_date, r.who_staging_id, r.cryptococcal_screening_status,\n" +
            "    r.dateofcervicalcancerscreening, r.resultofcervicalcancerscreening,\n" +
            "    r.cervicalcancerscreeningtypecode, r.cervicalcancertreatmentscreenedcode,\n" +
            "    -- age bands used by different report sections\n" +
            "    CASE WHEN r.age_group IN ('<1','1-4')                THEN 'lt5'\n" +
            "         WHEN r.age_group IN ('5-9','10-14')             THEN '514'\n" +
            "         WHEN r.age_group IS NOT NULL                    THEN '15plus' END AS band_tb,    -- ART-9..16 (from age_group)\n" +
            "    CASE WHEN r.age_years < 5                            THEN 'lt5'\n" +
            "         WHEN r.age_years BETWEEN 5 AND 14               THEN '514'\n" +
            "         WHEN r.age_years >= 15                          THEN '15plus' END AS band_yrs,   -- ART-17..21 (from age_years)\n" +
            "    (EXTRACT(YEAR FROM x.art_age) * 12 + EXTRACT(MONTH FROM x.art_age))::int AS art_months,\n" +
            "    (EXTRACT(YEAR FROM x.vl_age)  * 12 + EXTRACT(MONTH FROM x.vl_age))::int  AS vl_months,\n" +
            "    -- safe numeric casts: a bad string yields NULL instead of aborting the whole report\n" +
            "    CASE WHEN r.currentviralload ~ '^[0-9]+$' THEN r.currentviralload::numeric END AS vl_num,\n" +
            "    CASE WHEN NULLIF(r.cd4_data->>'cd4_result','') ~ '^\\s*-?[0-9]+(\\.[0-9]+)?\\s*$'\n" +
            "         THEN (r.cd4_data->>'cd4_result')::numeric END AS cd4_num\n" +
            "  FROM monthly_radet_table r\n" +
            "  CROSS JOIN params p\n" +
            "  CROSS JOIN LATERAL (SELECT AGE(p.as_of_date, r.artstartdate)           AS art_age,\n" +
            "                             AGE(p.as_of_date, r.dateofcurrentviralload) AS vl_age) x\n" +
            "),\n" +
            "\n" +
            "flagged AS MATERIALIZED (\n" +
            "  SELECT\n" +
            "    b.*,\n" +
            "    LOWER(b.currentstatus)                                                                  AS lstatus,\n" +
            "    LOWER(b.careentry)                                                                      AS lcareentry,\n" +
            "    (b.currentstatus = 'Active')                                                            AS active,\n" +
            "    (b.art_months >= 6 AND b.currentviralload IS NOT NULL AND b.vl_months < 12)             AS has_vl,   -- 'Failed' counts as a result (original OR-logic, see notes)\n" +
            "    (b.art_months >= 6 AND b.currentviralload IS NOT NULL AND b.vl_months < 12 AND b.vl_num <= 1000) AS vl_suppressed,\n" +
            "    (b.art_months >= 6 AND b.currentviralload IS NOT NULL AND b.vl_months < 12 AND b.vl_num >  1000) AS vl_unsuppressed,\n" +
            "    (b.who_staging_id IN ('121','122') OR b.cd4_num < 200)                                  AS who_cd4,\n" +
            "    (b.visit_date BETWEEN p.period_start AND p.as_of_date)                                  AS visited,\n" +
            "    (b.dateenrolled BETWEEN p.period_start AND p.period_end)                                AS enrolled_in_period,\n" +
            "    (b.dateofcervicalcancerscreening BETWEEN p.period_start AND p.period_end)               AS cerv_screened,\n" +
            "    (b.resultofcervicalcancerscreening ILIKE '%positive%')                                  AS cerv_pos,\n" +
            "    (b.dateoftbscreened BETWEEN p.tb_cohort_start AND p.tb_cohort_end\n" +
            "       AND b.tbstatus = 'Presumptive TB'\n" +
            "       AND b.specimensentdate BETWEEN p.tb_cohort_start AND p.tb_cohort_end\n" +
            "       AND b.dateoftbpositiveresult BETWEEN p.tb_cohort_start AND p.tb_cohort_end)          AS tb_active_case,\n" +
            "    (b.cryptococcal_screening_status = 'CRYPTOCOCCAL_SCREENING_STATUS_CR_AG_NEGATIVE')      AS cry_neg,\n" +
            "    (b.cryptococcal_screening_status = 'CRYPTOCOCCAL_SCREENING_STATUS_CR_AG_POSITIVE')      AS cry_pos\n" +
            "  FROM base b CROSS JOIN params p\n" +
            "),\n" +
            "\n" +
            "membership AS (\n" +
            "  SELECT\n" +
            "    m.metric,\n" +
            "    b.uniquepersonuuid AS person_id,\n" +
            "    b.gender,\n" +
            "    CASE m.basis WHEN 'g' THEN b.age_group WHEN 't' THEN b.band_tb ELSE b.band_yrs END AS band,\n" +
            "    b.is_kp,\n" +
            "    b.kp_typology_id AS kp_type\n" +
            "  FROM flagged b\n" +
            "  CROSS JOIN params p\n" +
            "  CROSS JOIN LATERAL (VALUES\n" +
            "    ('art1_newly_started',        'g', b.artstartdate BETWEEN p.period_start AND p.period_end AND b.lcareentry <> 'transfer-in'),\n" +
            "    ('art2_1st_line',             'g', b.active AND b.currentregimenline ILIKE '%1st line'),\n" +
            "    ('art2_2nd_line',             'g', b.active AND b.currentregimenline ILIKE '%2nd line'),\n" +
            "    ('art2_3rd_line',             'g', b.active AND b.currentregimenline ILIKE '%3rd line'),\n" +
            "    ('mmd_lt3',                   'g', b.active AND b.monthsofarvrefill::decimal < 3),\n" +
            "    ('mmd_3to5',                  'g', b.active AND b.monthsofarvrefill::decimal BETWEEN 3 AND 5),\n" +
            "    ('mmd_6plus',                 'g', b.active AND b.monthsofarvrefill::decimal >= 6),\n" +
            "    ('mmd_any',                   'g', b.active AND b.monthsofarvrefill > 0),\n" +
            "    ('art3_vl_tested',            'g', b.active AND b.has_vl),\n" +
            "    ('art4_vl_suppressed',        'g', b.active AND b.vl_suppressed),\n" +
            "    ('iit_stopped',               'g', b.lstatus = 'stopped treatment' AND b.currentstatusdate BETWEEN p.iit_start AND p.iit_end),\n" +
            "    ('iit_ltfu',                  'g', b.lstatus = 'iit'               AND b.currentstatusdate BETWEEN p.iit_start AND p.iit_end),\n" +
            "    ('iit_died',                  'g', b.lstatus = 'died'              AND b.currentstatusdate BETWEEN p.iit_start AND p.iit_end),\n" +
            "    ('iit_any',                   'g', b.lstatus IN ('stopped treatment','iit','died') AND b.currentstatusdate BETWEEN p.iit_start AND p.iit_end),\n" +
            "    ('restarted',                 'g', b.lstatus = 'restarted'      AND b.currentstatusdate BETWEEN p.status_start AND p.status_end),\n" +
            "    ('transferred_out',           'g', b.lstatus = 'transferred out' AND b.currentstatusdate BETWEEN p.status_start AND p.status_end),\n" +
            "    ('transferred_in',            'g', b.lcareentry = 'transfer-in'        AND b.currentstatusdate BETWEEN p.status_start AND p.status_end),\n" +
            "    -- ART-9 .. ART-13 (TB)\n" +
            "    ('tb_screened',               't', b.active AND b.dateoftbscreened BETWEEN p.period_start AND p.period_end AND b.tbstatus IS NOT NULL),\n" +
            "    ('tb_presumptive',            't', b.active AND b.dateoftbscreened BETWEEN p.period_start AND p.period_end AND b.tbstatus = 'Presumptive TB'),\n" +
            "    ('tb_presumptive_tested',     't', b.active AND b.dateoftbscreened BETWEEN p.period_start AND p.period_end AND b.tbstatus = 'Presumptive TB'\n" +
            "                                         AND b.specimensentdate BETWEEN p.period_start AND p.period_end),\n" +
            "    ('tb_active_disease',         't', b.active AND b.tb_active_case),\n" +
            "    ('tb_treatment_started',      't', b.active AND b.tb_active_case AND b.tbtreatmentstartdateraw BETWEEN p.tb_cohort_start AND p.tb_cohort_end),\n" +
            "    ('tpt_init',                  't', b.active AND b.pharmacytptstartdateraw BETWEEN p.period_start AND p.period_end),\n" +
            "    ('tpt_init_6h',               't', b.active AND b.pharm_6h_start_date     BETWEEN p.period_start AND p.period_end),\n" +
            "    ('tpt_init_3hp',              't', b.active AND b.pharm_3hp_start_date    BETWEEN p.period_start AND p.period_end),\n" +
            "    ('tpt_init_3rh',              't', b.active AND b.pharm_3rh_start_date    BETWEEN p.period_start AND p.period_end),\n" +
            "    ('tpt_done',                  't', b.active AND b.pharmacytptstartdateraw IS NOT NULL AND b.tptcompletiondateraw BETWEEN p.period_start AND p.period_end AND b.tptcompletionstatusraw = 'Treatment Completed'),\n" +
            "    ('tpt_done_6h',               't', b.active AND b.pharm_6h_start_date     IS NOT NULL AND b.tptcompletiondateraw BETWEEN p.period_start AND p.period_end AND b.tptcompletionstatusraw = 'Treatment Completed'),\n" +
            "    ('tpt_done_3hp',              't', b.active AND b.pharm_3hp_start_date    IS NOT NULL AND b.tptcompletiondateraw BETWEEN p.period_start AND p.period_end AND b.tptcompletionstatusraw = 'Treatment Completed'),\n" +
            "    ('tpt_done_3rh',              't', b.active AND b.pharm_3rh_start_date    IS NOT NULL AND b.tptcompletiondateraw BETWEEN p.period_start AND p.period_end AND b.tptcompletionstatusraw = 'Treatment Completed'),\n" +
            "    ('tpt_ever',                  't', b.active AND b.pharmacytpteverreceiveddateraw <= p.period_end),\n" +
            "    ('tpt_ever_6h',               't', b.active AND b.pharm_6h_any_date  <= p.period_end),\n" +
            "    ('tpt_ever_3hp',              't', b.active AND b.pharm_3hp_any_date <= p.period_end),\n" +
            "    ('tpt_ever_3rh',              't', b.active AND b.pharm_3rh_any_date <= p.period_end),\n" +
            "    ('enrolled_new',              'y', b.enrolled_in_period AND b.lcareentry <> 'transfer-in'),\n" +
            "    ('who_all',                   'y', b.visited AND b.who_cd4),\n" +
            "    ('who_new',                   'y', b.visited AND b.who_cd4 AND b.enrolled_in_period),\n" +
            "    ('who_unsuppressed',          'y', b.visited AND b.who_cd4 AND b.enrolled_in_period AND b.vl_unsuppressed),\n" +
            "    ('who_active_restart',        'y', b.visited AND b.who_cd4 AND b.enrolled_in_period AND b.lstatus = 'active restart'),\n" +
            "    ('ahd_neg_all',               'y', b.visited AND b.cry_neg),\n" +
            "    ('ahd_neg_new',               'y', b.visited AND b.cry_neg AND b.enrolled_in_period),\n" +
            "    ('ahd_neg_unsuppressed',      'y', b.visited AND b.cry_neg AND b.enrolled_in_period AND b.vl_unsuppressed),\n" +
            "    ('ahd_neg_active_restart',    'y', b.visited AND b.cry_neg AND b.enrolled_in_period AND b.lstatus = 'active restart'),\n" +
            "    ('ahd_pos_all',               'y', b.visited AND b.cry_pos),\n" +
            "    ('ahd_pos_new',               'y', b.visited AND b.cry_pos AND b.enrolled_in_period),\n" +
            "    ('ahd_pos_unsuppressed',      'y', b.visited AND b.cry_pos AND b.enrolled_in_period AND b.vl_unsuppressed),\n" +
            "    ('ahd_pos_active_restart',    'y', b.visited AND b.cry_pos AND b.enrolled_in_period AND b.lstatus = 'active restart'),\n" +
            "    ('crypto_meningitis_tx',      'y', b.visited AND b.cryptococcal_screening_status = 'CRYPTOCOCCAL_SCREENING_STATUS_COMMENCED_TREATMENT_FOR_CRYPTOCOCCAL_MENINGITIS'),\n" +
            "    ('cerv_screened',             'g', b.active AND b.cerv_screened),\n" +
            "    ('cerv_positive',             'g', b.active AND b.cerv_screened AND b.cerv_pos),\n" +
            "    ('cerv_negative',             'g', b.active AND b.cerv_screened AND b.resultofcervicalcancerscreening ILIKE '%negative%'),\n" +
            "    ('cerv_lesion',               'g', b.active AND b.cerv_screened AND b.resultofcervicalcancerscreening ILIKE '%lesion%'),\n" +
            "    ('cerv_suspected',            'g', b.active AND b.cerv_screened AND b.resultofcervicalcancerscreening ILIKE '%SUSPICIOUS_FOR_CANCER%'),\n" +
            "    ('cerv_type_first',           'g', b.active AND b.cerv_screened AND b.cervicalcancerscreeningtypecode = 'CERVICAL_CANCER_SCREENING_TYPE_FIRST_TIME_SCREENING'),\n" +
            "    ('cerv_type_rescreen',        'g', b.active AND b.cerv_screened AND b.cervicalcancerscreeningtypecode = 'CERVICAL_CANCER_SCREENING_TYPE_FOLLOW-UP_AFTER_PREVIOUS_NEGATIVE_RESULT_OR_SUSPECTED_CANCER'),\n" +
            "    ('cerv_type_post',            'g', b.active AND b.cerv_screened AND b.cervicalcancerscreeningtypecode = 'CERVICAL_CANCER_SCREENING_TYPE_POST-TREATMENT_FOLLOW-UP'),\n" +
            "    ('cervtx_cryo',               'g', b.active AND b.cerv_screened AND b.cerv_pos AND b.cervicalcancertreatmentscreenedcode = 'CERVICAL_CANCER_TREATMENT_CRYOTHERAPY'),\n" +
            "    ('cervtx_thermal',            'g', b.active AND b.cerv_screened AND b.cerv_pos AND b.cervicalcancertreatmentscreenedcode = 'CERVICAL_CANCER_TREATMENT__THERMAL_ABLATION'),\n" +
            "    ('cervtx_leep',               'g', b.active AND b.cerv_screened AND b.cerv_pos AND b.cervicalcancertreatmentscreenedcode = 'CERVICAL_CANCER_TREATMENT_LEEP'),\n" +
            "    ('cervtx_any',                'g', b.active AND b.cerv_screened AND b.cerv_pos AND b.cervicalcancertreatmentscreenedcode IN\n" +
            "                                         ('CERVICAL_CANCER_TREATMENT_CRYOTHERAPY','CERVICAL_CANCER_TREATMENT__THERMAL_ABLATION','CERVICAL_CANCER_TREATMENT_LEEP'))\n" +
            "  ) m(metric, basis, qualifies)\n" +
            "  WHERE m.qualifies\n" +
            "),\n" +
            "\n" +
            "report_block(block, seq, section_no, section, row_label) AS (VALUES\n" +
            "    ('art1',  1,  1, 'ART - 1', 'Number of people living with HIV newly started on ART during the month (excludes ART transfer-in)'),\n" +
            "    ('art2_1st',  2,  2, 'ART - 2', 'Number of people living with HIV and receiving ART and on 1st line regimen'),\n" +
            "    ('art2_2nd',  3,  2, 'ART - 2', 'Number of people living with HIV and receiving ART and on 2nd line regimen'),\n" +
            "    ('art2_3rd',  4,  2, 'ART - 2', 'Number of people living with HIV and receiving ART and on 3rd line regimen'),\n" +
            "    ('art2_mmd',  5,  2, 'ART - 2', 'Number of people living with HIV and receiving ART and on Multi-Month Dispensing'),\n" +
            "    ('art3',  6,  3, 'ART - 3', 'Number of people living with HIV on ART for at least 6 months with a viral load test result within the last 12 months'),\n" +
            "    ('art4',  7,  4, 'ART - 4', 'Number of PLHIV on ART (for at least 6 months) who have virologic suppression (≤1000 copies/ml) within the last 12 months'),\n" +
            "    ('art5',  8,  5, 'ART - 5', 'Number of people living with HIV on ART who had treatment interruption by the end of the reporting quarter  '),\n" +
            "    ('art6',  9,  6, 'ART - 6', 'Number of people living with HIV who restarted ART during the month '),\n" +
            "    ('art7', 10,  7, 'ART - 7', 'Number of people living with HIV who were transferred out during the month'),\n" +
            "    ('art8', 11,  8, 'ART - 8', 'Number of people living with HIV who were transferred in during the month'),\n" +
            "    ('tb9', 12,  9, 'ART - 9', 'Number of people living with HIV on ART (Including PMTCT) who were Clinically Screened for TB in HIV Treatment Settings'),\n" +
            "    ('tb10', 13, 10, 'ART - 10', 'Number of people living with HIV on ART with Presumptive TB during the month'),\n" +
            "    ('tb11', 14, 11, 'ART - 11', 'Number of people living with HIV on ART with Presumptive TB who were tested for TB during the month'),\n" +
            "    ('tb12', 15, 12, 'ART - 12', 'Number of people living with HIV on ART who have Active TB Disease'),\n" +
            "    ('tb13', 16, 13, 'ART - 13', 'Number of people living with HIV on ART with active TB disease who initiated TB treatment'),\n" +
            "    ('tpt14', 17, 14, 'ART - 14', 'Number of people living with HIV on ART who initiated TB preventive treatment (TPT)'),\n" +
            "    ('tpt15', 18, 15, 'ART - 15', 'Number of people living with HIV on ART who completed a course of TB preventive treatment among those who initiated TPT'),\n" +
            "    ('tpt16', 19, 16, 'ART - 16', 'Number of people living with HIV currently on ART who had ever received TB preventive treatment (TPT)'),\n" +
            "    ('enr17', 20, 17, 'ART - 17', 'Number of people living with HIV newly enrolled during the month'),\n" +
            "    ('who18', 21, 18, 'ART - 18', 'Number of people living with HIV with WHO clinical stages 3 and 4 and/or CD4 <200c/mm3 and children  ≤ 5 years (Advanced HIV Disease)'),\n" +
            "    ('ahd19', 22, 19, 'ART - 19', 'Number of people living with HIV with AHD screened for serum Cryptococcal Antigen (Serum CrAg Negative)'),\n" +
            "    ('crypto21', 23, 21, 'ART - 21', 'Number of people living with HIV started on treatment for Cryptococcal Meningitis '),\n" +
            "    ('cerv22', 24, 22, 'ART - 22', 'Number of women living with HIV on ART who have been screened for cervical cancer'),\n" +
            "    ('cervtx23', 25, 23, 'ART - 23', 'Number of women living with HIV on ART who have been screened positive for cervical cancer and eligible for treatment who received cryotherapy, thermal ablation or LEEP')\n" +
            "),\n" +
            "\n" +
            "grid_art AS (SELECT * FROM (VALUES      -- sex x 5-year age band + totals + key populations (ART-1,2,3,4)\n" +
            "    ( 1, 'male_lt1',   'Male',   '<1', false, NULL),\n" +
            "    ( 2, 'female_lt1', 'Female', '<1', false, NULL),\n" +
            "    ( 4, 'male_14',   'Male',   '1-4', false, NULL),\n" +
            "    ( 5, 'female_14', 'Female', '1-4', false, NULL),\n" +
            "    ( 7, 'male_59',   'Male',   '5-9', false, NULL),\n" +
            "    ( 8, 'female_59', 'Female', '5-9', false, NULL),\n" +
            "    (10, 'male_1014',   'Male',   '10-14', false, NULL),\n" +
            "    (11, 'female_1014', 'Female', '10-14', false, NULL),\n" +
            "    (13, 'male_1519',   'Male',   '15-19', false, NULL),\n" +
            "    (14, 'female_1519', 'Female', '15-19', false, NULL),\n" +
            "    (16, 'male_2024',   'Male',   '20-24', false, NULL),\n" +
            "    (17, 'female_2024', 'Female', '20-24', false, NULL),\n" +
            "    (19, 'male_2529',   'Male',   '25-29', false, NULL),\n" +
            "    (20, 'female_2529', 'Female', '25-29', false, NULL),\n" +
            "    (22, 'male_3034',   'Male',   '30-34', false, NULL),\n" +
            "    (23, 'female_3034', 'Female', '30-34', false, NULL),\n" +
            "    (25, 'male_3539',   'Male',   '35-39', false, NULL),\n" +
            "    (26, 'female_3539', 'Female', '35-39', false, NULL),\n" +
            "    (28, 'male_4044',   'Male',   '40-44', false, NULL),\n" +
            "    (29, 'female_4044', 'Female', '40-44', false, NULL),\n" +
            "    (31, 'male_4549',   'Male',   '45-49', false, NULL),\n" +
            "    (32, 'female_4549', 'Female', '45-49', false, NULL),\n" +
            "    (34, 'male_50plus',   'Male',   '50+', false, NULL),\n" +
            "    (35, 'female_50plus', 'Female', '50+', false, NULL),\n" +
            "    (37, 'total_male',   'Male',   NULL, false, NULL),\n" +
            "    (38, 'total_female', 'Female', NULL, false, NULL),\n" +
            "    (39, 'total',        NULL,     NULL, false, NULL),\n" +
            "    (39, 'total_kp_msm',  NULL, NULL, true, 'KP_TYPE_MSM'),\n" +
            "    (39, 'total_kp_fsw',  NULL, NULL, true, 'KP_TYPE_FSW'),\n" +
            "    (39, 'total_kp_pwid', NULL, NULL, true, 'KP_TYPE_PWID'),\n" +
            "    (39, 'total_kp_tg',   NULL, NULL, true, 'KP_TYPE_TG'),\n" +
            "    (39, 'total_kp_picc', NULL, NULL, true, 'KP_TYPE_PERSONS_IN_CUSTODIAL_CENTERS'),\n" +
            "    (39, 'total_kp',      NULL, NULL, true, NULL)\n" +
            "  ) g(ord, column_key, gender, band, kp_only, kp_type)\n" +
            "),\n" +
            "grid_tb AS (SELECT * FROM (VALUES\n" +
            "    ( 1, 'male_lt5',     'Male',   'lt5',    false, NULL), ( 2, 'female_lt5',   'Female', 'lt5',    false, NULL), ( 3, 'total_lt5',    NULL, 'lt5',    false, NULL),\n" +
            "    ( 4, 'male_514',     'Male',   '514',    false, NULL), ( 5, 'female_514',   'Female', '514',    false, NULL), ( 6, 'total_514',    NULL, '514',    false, NULL),\n" +
            "    ( 7, 'male_15plus',  'Male',   '15plus', false, NULL), ( 8, 'female_15plus','Female', '15plus', false, NULL), ( 9, 'total_15plus', NULL, '15plus', false, NULL),\n" +
            "    (10, 'total_male',   'Male',   NULL,     false, NULL), (11, 'total_female', 'Female', NULL,     false, NULL), (12, 'total',        NULL, NULL,     false, NULL)\n" +
            "  ) g(ord, column_key, gender, band, kp_only, kp_type)\n" +
            "),\n" +
            "\n" +
            "layout AS (\n" +
            "  SELECT t.block, t.metric, g.ord, g.column_key, g.gender, g.band, g.kp_only, g.kp_type\n" +
            "  FROM (VALUES ('art1','art1_newly_started'), ('art2_1st','art2_1st_line'), ('art2_2nd','art2_2nd_line'),\n" +
            "               ('art2_3rd','art2_3rd_line'),  ('art3','art3_vl_tested'),    ('art4','art4_vl_suppressed')) t(block, metric)\n" +
            "  CROSS JOIN grid_art g\n" +
            "\n" +
            "  UNION ALL\n" +
            "  SELECT * FROM (VALUES\n" +
            "    ('art2_mmd', 'mmd_lt3',   1, 'total_mmdlt3',   NULL, NULL, false, NULL),\n" +
            "    ('art2_mmd', 'mmd_3to5',  2, 'total_mmd35',    NULL, NULL, false, NULL),\n" +
            "    ('art2_mmd', 'mmd_6plus', 3, 'total_mmd6plus', NULL, NULL, false, NULL),\n" +
            "    ('art2_mmd', 'mmd_any',  39, 'total',          NULL, NULL, false, NULL),\n" +
            "    ('art5', 'iit_stopped', 1, 'total_stopped_treatment', NULL, NULL, false, NULL),\n" +
            "    ('art5', 'iit_ltfu',    2, 'total_lost_to_followup',  NULL, NULL, false, NULL),\n" +
            "    ('art5', 'iit_died',    3, 'total_dead',              NULL, NULL, false, NULL),\n" +
            "    ('art5', 'iit_any',     4, 'total',                   NULL, NULL, false, NULL),\n" +
            "    ('art6', 'restarted',        1, 'total', NULL, NULL, false, NULL),\n" +
            "    ('art7', 'transferred_out',  1, 'total', NULL, NULL, false, NULL),\n" +
            "    ('art8', 'transferred_in',   1, 'total', NULL, NULL, false, NULL)\n" +
            "  ) x(block, metric, ord, column_key, gender, band, kp_only, kp_type)\n" +
            "\n" +
            "  UNION ALL\n" +
            "  SELECT t.block, t.metric, g.ord, g.column_key, g.gender, g.band, g.kp_only, g.kp_type\n" +
            "  FROM (VALUES ('tb9','tb_screened'), ('tb10','tb_presumptive'), ('tb11','tb_presumptive_tested'),\n" +
            "               ('tb12','tb_active_disease'), ('tb13','tb_treatment_started')) t(block, metric)\n" +
            "  CROSS JOIN grid_tb g\n" +
            "\n" +
            "  UNION ALL\n" +
            "  SELECT b.block,\n" +
            "         CASE c.src WHEN 'all' THEN b.m_all WHEN '6h' THEN b.m_6h WHEN '3hp' THEN b.m_3hp ELSE b.m_3rh END,\n" +
            "         c.ord,\n" +
            "         COALESCE(c.column_key, CASE c.src WHEN '6h' THEN b.k_6h WHEN '3hp' THEN b.k_3hp ELSE b.k_3rh END),\n" +
            "         c.gender, c.band, false, NULL\n" +
            "  FROM (VALUES\n" +
            "    ('tpt14','tpt_init','tpt_init_6h','tpt_init_3hp','tpt_init_3rh','section_total_6h','section_total_3hp','section_total_3rh'),\n" +
            "    ('tpt15','tpt_done','tpt_done_6h','tpt_done_3hp','tpt_done_3rh','section_total_completed_6h','section_total_completed_3hp','section_total_completed_3rh'),\n" +
            "    ('tpt16','tpt_ever','tpt_ever_6h','tpt_ever_3hp','tpt_ever_3rh','section_total_ever_6h','section_total_ever_3hp','section_total_ever_3rh')\n" +
            "  ) b(block, m_all, m_6h, m_3hp, m_3rh, k_6h, k_3hp, k_3rh)\n" +
            "  CROSS JOIN (VALUES\n" +
            "    ( 1,'male_lt5','Male','lt5','all'), ( 2,'female_lt5','Female','lt5','all'), ( 3,'total_lt5',NULL,'lt5','all'),\n" +
            "    ( 4,'male_514','Male','514','all'), ( 5,'female_514','Female','514','all'), ( 6,'total_514',NULL,'514','all'),\n" +
            "    ( 7,'male_15plus','Male','15plus','all'), ( 8,'female_15plus','Female','15plus','all'), ( 9,'total_15plus',NULL,'15plus','all'),\n" +
            "    (10,'male_lt5_6H','Male','lt5','6h'),   (11,'female_lt5_6H','Female','lt5','6h'),\n" +
            "    (12,'male_15plus_6H','Male','15plus','6h'), (13,'female_15plus_6H','Female','15plus','6h'),\n" +
            "    (14,'male_lt5_3HP','Male','lt5','3hp'), (15,'female_lt5_3HP','Female','lt5','3hp'),\n" +
            "    (16,'male_15plus_3HP','Male','15plus','3hp'), (17,'female_15plus_3HP','Female','15plus','3hp'),\n" +
            "    (18,'male_lt5_3RH','Male','lt5','3rh'), (19,'female_lt5_3RH','Female','lt5','3rh'),\n" +
            "    (20,'male_15plus_3RH','Male','15plus','3rh'), (21,'female_15plus_3RH','Female','15plus','3rh'),\n" +
            "    (22,'total_male','Male',NULL,'all'), (23,'total_female','Female',NULL,'all'),\n" +
            "    (24,NULL,NULL,NULL,'6h'), (25,NULL,NULL,NULL,'3hp'), (26,NULL,NULL,NULL,'3rh'),\n" +
            "    (27,'total',NULL,NULL,'all')\n" +
            "  ) c(ord, column_key, gender, band, src)\n" +
            "\n" +
            "  UNION ALL\n" +
            "  SELECT b.block, b.metric,\n" +
            "         b.ord_base + c.pos - CASE WHEN b.skip_f514 AND c.pos > 4 THEN 1 ELSE 0 END,\n" +
            "         CASE WHEN c.gender IS NULL THEN 'total' || b.infix || b.status\n" +
            "              ELSE LOWER(c.gender) || b.infix || b.status || '_' || c.band END,\n" +
            "         c.gender, c.band, false, NULL\n" +
            "  FROM (VALUES\n" +
            "    -- block      metric                    ord_base infix              status       skip_f514\n" +
            "    ('enr17',    'enrolled_new',                 0, '',                 '',          false),\n" +
            "    ('crypto21', 'crypto_meningitis_tx',         0, '',                 '',          false),\n" +
            "    ('who18',    'who_all',                      0, '',                 '',          false),\n" +
            "    ('who18',    'who_new',                      7, '_newly_enrolled',  '',          false),\n" +
            "    ('who18',    'who_unsuppressed',            14, '_unsuppressed',    '',          true),\n" +
            "    ('who18',    'who_active_restart',          20, '_active_restart',  '',          false),\n" +
            "    ('ahd19',    'ahd_neg_all',                  0, '',                 '_negative', false),\n" +
            "    ('ahd19',    'ahd_neg_new',                  7, '_newly_enrolled',  '_negative', false),\n" +
            "    ('ahd19',    'ahd_neg_unsuppressed',        14, '_unsuppressed',    '_negative', true),\n" +
            "    ('ahd19',    'ahd_neg_active_restart',      20, '_active_restart',  '_negative', false),\n" +
            "    ('ahd19',    'ahd_pos_all',                  0, '',                 '_positive', false),\n" +
            "    ('ahd19',    'ahd_pos_new',                  7, '_newly_enrolled',  '_positive', false),\n" +
            "    ('ahd19',    'ahd_pos_unsuppressed',        14, '_unsuppressed',    '_positive', true),\n" +
            "    ('ahd19',    'ahd_pos_active_restart',      20, '_active_restart',  '_positive', false)\n" +
            "  ) b(block, metric, ord_base, infix, status, skip_f514)\n" +
            "  CROSS JOIN (VALUES (1,'Male','lt5'), (2,'Female','lt5'), (3,'Male','514'), (4,'Female','514'),\n" +
            "                     (5,'Male','15plus'), (6,'Female','15plus'), (7,NULL,NULL)) c(pos, gender, band)\n" +
            "  WHERE NOT (b.skip_f514 AND c.pos = 4)\n" +
            "\n" +
            "  UNION ALL\n" +
            "  SELECT m.block, m.metric, m.ord_base + a.pos, m.prefix || '_' || a.code, 'Female', a.band, false, NULL\n" +
            "  FROM (VALUES ('cerv22','cerv_positive','positive',0), ('cerv22','cerv_negative','negative',8),\n" +
            "               ('cerv22','cerv_lesion','lesion',16),    ('cerv22','cerv_suspected','suspected',24),\n" +
            "               ('cervtx23','cervtx_cryo','cryo',0),     ('cervtx23','cervtx_thermal','thermal',9),\n" +
            "               ('cervtx23','cervtx_leep','leep',18)) m(block, metric, prefix, ord_base)\n" +
            "  CROSS JOIN (VALUES (1,'1519','15-19'), (2,'2024','20-24'), (3,'2529','25-29'), (4,'3034','30-34'),\n" +
            "                     (5,'3539','35-39'), (6,'4044','40-44'), (7,'4549','45-49'), (8,'50plus','50+')) a(pos, code, band)\n" +
            "\n" +
            "  UNION ALL\n" +
            "  SELECT * FROM (VALUES\n" +
            "    ('cerv22', 'cerv_type_first',    33, 'type_first_time',      'Female', NULL, false, NULL),\n" +
            "    ('cerv22', 'cerv_type_rescreen', 34, 'type_rescreening',     'Female', NULL, false, NULL),\n" +
            "    ('cerv22', 'cerv_type_post',     35, 'type_post_treatment',  'Female', NULL, false, NULL),\n" +
            "    ('cerv22', 'cerv_positive',      36, 'total_positive',       'Female', NULL, false, NULL),\n" +
            "    ('cerv22', 'cerv_negative',      37, 'total_negative',       'Female', NULL, false, NULL),\n" +
            "    ('cerv22', 'cerv_lesion',        38, 'total_lesion',         'Female', NULL, false, NULL),\n" +
            "    ('cerv22', 'cerv_suspected',     39, 'total_suspected',      'Female', NULL, false, NULL),\n" +
            "    ('cerv22', 'cerv_screened',      40, 'total',                'Female', NULL, false, NULL),\n" +
            "    ('cervtx23','cervtx_cryo',        9, 'total_cryotherapy',    'Female', NULL, false, NULL),\n" +
            "    ('cervtx23','cervtx_thermal',    18, 'total_thermal_ablation','Female', NULL, false, NULL),\n" +
            "    ('cervtx23','cervtx_leep',       27, 'total_leep',           'Female', NULL, false, NULL),\n" +
            "    ('cervtx23','cervtx_any',        28, 'total',                'Female', NULL, false, NULL)\n" +
            "  ) x(block, metric, ord, column_key, gender, band, kp_only, kp_type)\n" +
            "),\n" +
            "\n" +
            "cell AS (\n" +
            "  SELECT l.*, ROW_NUMBER() OVER (ORDER BY l.block, l.metric, l.ord, l.column_key) AS cell_id\n" +
            "  FROM layout l\n" +
            "),\n" +
            "cell_count AS (\n" +
            "  SELECT c.cell_id, COUNT(DISTINCT m.person_id COLLATE \"C\") AS value\n" +
            "  FROM cell c\n" +
            "  LEFT JOIN membership m\n" +
            "         ON  m.metric = c.metric\n" +
            "         AND (c.gender IS NULL OR m.gender = c.gender)\n" +
            "         AND (c.band   IS NULL OR m.band   = c.band)\n" +
            "         AND (NOT c.kp_only OR (m.is_kp IS TRUE AND (c.kp_type IS NULL OR m.kp_type = c.kp_type)))\n" +
            "  GROUP BY c.cell_id\n" +
            ")\n" +
            "SELECT\n" +
            "  c.ord,\n" +
            "  rb.section,\n" +
            "  rb.row_label   AS rowLabel,\n" +
            "  c.column_key   AS columnKey,\n" +
            "  n.value\n" +
            "FROM cell c\n" +
            "JOIN cell_count n     USING (cell_id)\n" +
            "JOIN report_block rb  ON rb.block = c.block\n" +
            "ORDER BY rb.section_no, rb.seq, c.ord, c.column_key";
}
