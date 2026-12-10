//package org.lamisplus.modules.report.repository.queries;
//
//public class ARTMsfQuery {
//
//    public static final String ART_MSF_REPORT_QUERY = String.join("WITH monthly_radet_table AS MATERIALIZED(", "WITH bio_data AS (SELECT DISTINCT (p.uuid) AS personUuid,p.hospital_number AS hospitalNumber,\n" +
//            "\tEXTRACT(YEAR FROM  AGE(?3, date_of_birth)) AS age,\n" +
//            "\tINITCAP(p.sex) AS gender,\n" +
//            "\tp.date_of_birth AS dateOfBirth,\n" +
//            "\tfacility.name AS facilityName,\n" +
//            "\tfacility_lga.name AS lga,\n" +
//            "\tfacility_state.name AS state,\n" +
//            "\tboui.code AS datimId,\n" +
//            "\tp.date_of_registration as dateOfRegistration,\n" +
//            "\tCAST(EXTRACT(YEAR FROM AGE(date_of_birth)) AS int) AS age_years,\n" +
//            "\tCASE\n" +
//            "\t\t            WHEN date_of_birth IS NULL THEN 'Unknown'\n" +
//            "\t\t            WHEN EXTRACT(YEAR FROM AGE(date_of_birth)) < 1 THEN '<1'\n" +
//            "\t\t            WHEN EXTRACT(YEAR FROM AGE(date_of_birth)) BETWEEN 1 AND 4 THEN '1-4'\n" +
//            "\t\t            WHEN EXTRACT(YEAR FROM AGE(date_of_birth)) BETWEEN 5 AND 9 THEN '5-9'\n" +
//            "\t\t            WHEN EXTRACT(YEAR FROM AGE(date_of_birth)) BETWEEN 10 AND 14 THEN '10-14'\n" +
//            "\t\t            WHEN EXTRACT(YEAR FROM AGE(date_of_birth)) BETWEEN 15 AND 19 THEN '15-19'\n" +
//            "\t\t            WHEN EXTRACT(YEAR FROM AGE(date_of_birth)) BETWEEN 20 AND 24 THEN '20-24'\n" +
//            "\t\t            WHEN EXTRACT(YEAR FROM AGE(date_of_birth)) BETWEEN 25 AND 29 THEN '25-29'\n" +
//            "\t\t            WHEN EXTRACT(YEAR FROM AGE(date_of_birth)) BETWEEN 30 AND 34 THEN '30-34'\n" +
//            "\t\t            WHEN EXTRACT(YEAR FROM AGE(date_of_birth)) BETWEEN 35 AND 39 THEN '35-39'\n" +
//            "\t\t            WHEN EXTRACT(YEAR FROM AGE(date_of_birth)) BETWEEN 40 AND 44 THEN '40-44'\n" +
//            "\t\t            WHEN EXTRACT(YEAR FROM AGE(date_of_birth)) BETWEEN 45 AND 49 THEN '45-49'\n" +
//            "\t\t            ELSE '50+'\n" +
//            "\t\t        END AS age_group\n" +
//            "\tFROM patient_person p\n" +
//            "\tINNER JOIN base_organisation_unit facility ON facility.id = facility_id\n" +
//            "\tINNER JOIN base_organisation_unit facility_lga ON facility_lga.id = facility.parent_organisation_unit_id\n" +
//            "\tINNER JOIN base_organisation_unit facility_state ON facility_state.id = facility_lga.parent_organisation_unit_id\n" +
//            "\tINNER JOIN base_organisation_unit_identifier boui ON boui.organisation_unit_id = facility_id AND boui.name='DATIM_ID'\n" +
//            "\tINNER JOIN hiv_enrollment_commencement h ON h.person_uuid = p.uuid\n" +
//            "\tWHERE p.facility_id = ?1 AND p.archived = 0\n" +
//            "\t),\n" +
//            "\thivEnrollment AS (\n" +
//            "\tSELECT person_uuid personUuid101, unique_id uniqueId, date_art_started artStartDate, dateEnrolled, hrt.description regimenLineAtStart, is_kp, kp_typology_id,\n" +
//            "\thr.description regimenAtStart, ecareEntry.display careEntry, eSetting.display enrollmentSetting, ovc_unique_id ovcNumber, household_unique_number householdNumber,\n" +
//            "\thrInh.description tpt_medication, tpt_dose, tpt_start_date, tpt_completed, tpt_completion_date, cd_4 FROM (\n" +
//            "\tSELECT person_uuid, unique_id, is_kp, kp_typology_id, COALESCE(date_art_started,visit_date,date_enrolled_in_hiv_care) date_art_started, COALESCE(date_enrolled_in_hiv_care, visit_date) dateEnrolled,\n" +
//            "\tvisit_date, regimen_line_id, regimen_id, care_entry_point_id, enrollment_setting, ovc_data->>'ovc_unique_id' ovc_unique_id, ovc_data->>'household_unique_number' household_unique_number,\n" +
//            "\ttpt_medication, tpt_dose, tpt_start_date, tpt_completed, tpt_completion_date,COALESCE(cd4_at_art_start, cd4_percentage) AS cd_4,\n" +
//            "\tROW_NUMBER() OVER (PARTITION BY person_uuid ORDER by visit_date DESC) rnkk\n" +
//            "\tFROM hiv_enrollment_commencement\n" +
//            "\tWHERE archived = 0 AND visit_date BETWEEN ?2 AND ?3 AND facility_id = ?1 AND CAST(regimen_line_id AS INTEGER) IN (1,2,3,4,14, 16)\n" +
//            "\t) sub\n" +
//            "\tLEFT JOIN base_application_codeset eSetting ON eSetting.code = sub.enrollment_setting\n" +
//            "\tLEFT JOIN base_application_codeset ecareEntry ON ecareEntry.code = sub.care_entry_point_id\n" +
//            "\tLEFT JOIN hiv_regimen hrInh ON hrInh.id = sub.tpt_medication\n" +
//            "\tINNER JOIN hiv_regimen hr ON hr.id = sub.regimen_id\n" +
//            "\tINNER JOIN hiv_regimen_type hrt ON hrt.id = sub.regimen_line_id AND sub.regimen_line_id IN (1,2,3,4,14, 16)\n" +
//            "\tWHERE rnkk = 1\n" +
//            "\t),\n" +
//            "\tpatient_lga as (select DISTINCT ON (personUuid) personUuid as personUuid11,\n" +
//            "\tcase when (addr ~ '^[0-9\\\\\\\\.]+$') =TRUE\n" +
//            "\t then (select name from base_organisation_unit where id = cast(addr as int)) ELSE\n" +
//            "\t(select name from base_organisation_unit where id = cast(facilityLga as int)) end as lgaOfResidence\n" +
//            "\tfrom (\n" +
//            "\t select pp.uuid AS personUuid, facility_lga.parent_organisation_unit_id AS facilityLga, (jsonb_array_elements(pp.address->'address')->>'district') as addr from patient_person pp\n" +
//            "\tLEFT JOIN base_organisation_unit facility_lga ON facility_lga.id = CAST (pp.organization->'id' AS INTEGER)\n" +
//            "\t) dt),\n" +
//            "\tcurrent_clinical AS (SELECT * FROM (\n" +
//            "\tSELECT tvs.person_uuid AS person_uuid10, hac.visit_date, CAST(tvs.capture_date AS DATE),\n" +
//            "\tCASE\n" +
//            "\tWHEN hac.tb_screen IS NOT NULL THEN hac.visit_date\n" +
//            "\tELSE NULL\n" +
//            "\tEND AS dateOfTbScreened1, who_staging_id, cd4_data, cryptococcal_screening_status,\n" +
//            "\t(CASE\n" +
//            "\tWHEN INITCAP(pp.sex) = 'Male' THEN NULL\n" +
//            "\tWHEN hac.pregnancy_status IS NOT NULL THEN preg.display\n" +
//            "\tEND ) AS pregnancyStatus, bac.display AS currentClinicalStage,\n" +
//            "\tbody_weight AS currentWeight, tbs.display AS tbStatus1, bacDsdStatus.display dsd_status, bacDsdModel.display dsd_model, date_devolved,\n" +
//            "\tROW_NUMBER() OVER (PARTITION BY hac.person_uuid ORDER BY hac.visit_date DESC) AS rnkkkk\n" +
//            "\tFROM hiv_art_clinical hac\n" +
//            "\tINNER JOIN triage_vital_sign tvs ON tvs.uuid = hac.vital_sign_uuid\n" +
//            "\tLEFT JOIN patient_person pp ON hac.person_uuid = pp.uuid\n" +
//            "\tINNER JOIN hiv_enrollment_commencement he ON he.person_uuid = hac.person_uuid\n" +
//            "\tLEFT JOIN base_application_codeset bacDsdStatus ON bacDsdStatus.code = hac.dsd_status\n" +
//            "\tLEFT JOIN base_application_codeset bacDsdModel ON bacDsdModel.code = hac.dsd_model\n" +
//            "\tLEFT JOIN base_application_codeset bac ON bac.id = hac.clinical_stage_id\n" +
//            "\tLEFT JOIN base_application_codeset preg ON preg.code = hac.pregnancy_status\n" +
//            "\tLEFT JOIN base_application_codeset tbs ON tbs.id = CASE WHEN hac.tb_status ~ '^[0-9]+$' THEN CAST(hac.tb_status AS INTEGER) ELSE 0 END  \n" +
//            "\tWHERE hac.archived = 0 AND he.archived = 0 AND tvs.archived = 0 AND he.facility_id = ?1  AND hac.visit_date BETWEEN ?2 AND ?3) subQ where rnkkkk = 1\n" +
//            "\t),\n" +
//            "\tsample_collection_date AS (\n" +
//            "\t  SELECT sample.date_sample_collected as dateOfViralLoadSampleCollection, patient_uuid as person_uuid120  FROM (\n" +
//            "\tSELECT lt.viral_load_indication, sm.facility_id,CAST(sm.date_sample_collected AS DATE), sm.patient_uuid, sm.archived, ROW_NUMBER () OVER (PARTITION BY sm.patient_uuid ORDER BY date_sample_collected DESC) as rnkk\n" +
//            "\tFROM public.laboratory_sample  sm\n" +
//            "\t  INNER JOIN public.laboratory_test lt ON lt.id = sm.test_id\n" +
//            "\tWHERE lt.lab_test_id=16 AND CAST(sm.date_sample_collected AS DATE) <= ?3 AND (sm.archived is null OR sm.archived = 0)\n" +
//            "\tAND  lt.viral_load_indication !=719\n" +
//            "\tAND sm.date_sample_collected IS NOT null\n" +
//            "\t )as sample\n" +
//            "\tWHERE sample.rnkk = 1 AND sample.facility_id = ?1),\n" +
//            "\ttbstatus as (\n" +
//            "\tWITH cs AS (\n" +
//            "\tWITH FilteredObservations AS (\n" +
//            "\t SELECT id, person_uuid, date_of_observation AS dateOfTbScreened,\n" +
//            "\t(CASE\n" +
//            "\tWHEN data->'tbIptScreening'->>'status' = 'Presumptive TB and referred for evaluation'\n" +
//            "\tTHEN 'Presumptive TB'\n" +
//            "\tELSE data->'tbIptScreening'->>'status'\n" +
//            "\t END) AS tbStatus,\n" +
//            "\tCASE\n" +
//            "\tWHEN EXTRACT(MONTH FROM CAST (date_of_observation AS DATE)) BETWEEN 10 AND 12\n" +
//            "\tOR EXTRACT(MONTH FROM CAST (date_of_observation AS DATE)) BETWEEN 1 AND 3\n" +
//            "\tTHEN 'October - March'\n" +
//            "\tWHEN EXTRACT(MONTH FROM CAST (date_of_observation AS DATE)) BETWEEN 4 AND 9\n" +
//            "\tTHEN 'April - September'\n" +
//            "\t END AS reportingPeriod,\n" +
//            "\tEXTRACT(YEAR FROM date_of_observation) AS yearOfReporting,\n" +
//            "\t data->'tbIptScreening'->>'tbScreeningType' AS tbScreeningType,\n" +
//            "\t ROW_NUMBER() OVER (PARTITION BY person_uuid ORDER BY date_of_observation DESC) AS rowNums\n" +
//            "\t FROM\n" +
//            "\t hiv_observation\n" +
//            "\t WHERE\n" +
//            "\t type = 'Chronic Care'\n" +
//            "\t AND data IS NOT NULL AND archived = 0\n" +
//            "\t -- Peter Start\n" +
//            "\t-- AND date_of_observation BETWEEN (CAST (?3 AS DATE) - INTERVAL '6 MONTHS') AND CAST(?3 AS DATE)\n" +
//            "\t-- Peter End\n" +
//            "\t),\n" +
//            "\tFilteredLatestObservations AS (\n" +
//            "\t SELECT id, person_uuid, dateOfTbScreened, tbStatus, tbScreeningType, reportingPeriod, yearOfReporting\n" +
//            "\t FROM\n" +
//            "\t FilteredObservations\n" +
//            "\t WHERE rowNums = 1\n" +
//            "\t),\n" +
//            "\tReportingPeriod AS (\n" +
//            "\t SELECT\n" +
//            "\t CASE\n" +
//            "\tWHEN EXTRACT(MONTH FROM CAST (?3 AS DATE)) BETWEEN 10 AND 12\n" +
//            "\tOR EXTRACT(MONTH FROM CAST (?3 AS DATE)) BETWEEN 1 AND 3\n" +
//            "\tTHEN 'October - March'\n" +
//            "\tWHEN EXTRACT(MONTH FROM CAST (?3 AS DATE)) BETWEEN 4 AND 9\n" +
//            "\tTHEN 'April - September'\n" +
//            "\t END AS currentReportingPeriod\n" +
//            "\t),\n" +
//            "\tPresumptiveCheck AS (\n" +
//            "\tSELECT DISTINCT person_uuid, ho.date_of_observation dateScreened, ho.data->'tbIptScreening'->>'status' AS tbStatus, ho.data->'tbIptScreening'->>'tbScreeningType' tbScreeningType,\n" +
//            "\tCASE\n" +
//            "\tWHEN EXTRACT(MONTH FROM CAST (ho.date_of_observation AS DATE)) BETWEEN 10 AND 12\n" +
//            "\tOR EXTRACT(MONTH FROM CAST (ho.date_of_observation AS DATE)) BETWEEN 1 AND 3\n" +
//            "\tTHEN 'October - March'\n" +
//            "\tWHEN EXTRACT(MONTH FROM CAST (ho.date_of_observation AS DATE)) BETWEEN 4 AND 9\n" +
//            "\tTHEN 'April - September'\n" +
//            "\t END AS preSumpReportingPeriod\n" +
//            "\tFROM hiv_observation ho\n" +
//            "\t  WHERE ho.type = 'Chronic Care'\n" +
//            "\tAND ho.data IS NOT NULL\n" +
//            "\t-- Peter Start\n" +
//            "\t-- AND ho.archived = 0 AND ho.date_of_observation BETWEEN (CAST (?3 AS DATE) - INTERVAL '6 MONTHS') AND CAST(?3 AS DATE)\n" +
//            "\t-- Peter End\n" +
//            "\tAND ho.data->'tbIptScreening'->>'status' ILIKE 'Presumptive TB%'\n" +
//            "\t)\n" +
//            "\tSELECT\n" +
//            "\tlo.id,\n" +
//            "\tlo.person_uuid,\n" +
//            "\tCASE WHEN rp.currentReportingPeriod = pc.preSumpReportingPeriod THEN pc.tbStatus\n" +
//            "\tWHEN lo.reportingPeriod = rp.currentReportingPeriod  THEN lo.tbStatus ELSE NULL END AS tbStatus,\n" +
//            "\tCASE WHEN rp.currentReportingPeriod = pc.preSumpReportingPeriod THEN pc.dateScreened\n" +
//            "\tWHEN lo.reportingPeriod = rp.currentReportingPeriod  THEN lo.dateOfTbScreened ELSE NULL END AS dateOfTbScreened,\n" +
//            "\tCASE WHEN rp.currentReportingPeriod = pc.preSumpReportingPeriod THEN pc.tbScreeningType\n" +
//            "\tWHEN lo.reportingPeriod = rp.currentReportingPeriod  THEN lo.tbScreeningType ELSE NULL END AS tbScreeningType\n" +
//            "\t  FROM\n" +
//            "\tFilteredLatestObservations lo\n" +
//            "\tLEFT JOIN PresumptiveCheck pc ON  pc.person_uuid = lo.person_uuid\n" +
//            "\tCROSS JOIN ReportingPeriod rp\n" +
//            "\t)\n" +
//            "\tSELECT * FROM cs ),\n" +
//            "\ttblam AS (\n" +
//            "\t  SELECT\n" +
//            "\t*\n" +
//            "\t  FROM (\n" +
//            "\t SELECT\n" +
//            "\t CAST(lr.date_result_reported AS DATE) AS dateOfLastTbLam,\n" +
//            "\t lr.patient_uuid as personuuidtblam,\n" +
//            "\t lr.result_reported as tbLamResult,\n" +
//            "\t ROW_NUMBER () OVER (\n" +
//            "\tPARTITION BY lr.patient_uuid\n" +
//            "\tORDER BY\n" +
//            "\tlr.date_result_reported DESC\n" +
//            "\t ) as rank2333\n" +
//            "\t FROM\n" +
//            "\t laboratory_result lr\n" +
//            "\t INNER JOIN public.laboratory_test lt on lr.test_id = lt.id\n" +
//            "\t WHERE\n" +
//            "\t lt.lab_test_id = 51\n" +
//            "\t AND lr.date_result_reported IS NOT NULL\n" +
//            "\t AND lr.date_result_reported <= ?3\n" +
//            "\t AND lr.date_result_reported >= ?2\n" +
//            "\t AND lr.result_reported is NOT NULL\n" +
//            "\t AND lr.archived = 0\n" +
//            "\t AND lr.facility_id = ?1\n" +
//            "\t) as tblam\n" +
//            "\t  WHERE\n" +
//            "\ttblam.rank2333 = 1\n" +
//            "\t),\n" +
//            "\tcurrent_vl_result AS (SELECT * FROM (\n" +
//            "\t  SELECT CAST(ls.date_sample_collected AS DATE ) AS dateOfCurrentViralLoadSample, sm.patient_uuid as person_uuid130 , sm.facility_id as vlFacility, sm.archived as vlArchived, acode.display as viralLoadIndication, sm.result_reported as currentViralLoad,CAST(sm.date_result_reported AS DATE) as dateOfCurrentViralLoad,\n" +
//            "\tROW_NUMBER () OVER (PARTITION BY sm.patient_uuid ORDER BY ls.date_sample_collected DESC) as rank2\n" +
//            "\t  FROM public.laboratory_result  sm\n" +
//            "\t INNER JOIN public.laboratory_test  lt on sm.test_id = lt.id\n" +
//            "\t  INNER JOIN public.laboratory_sample ls on ls.test_id = lt.id\n" +
//            "\t INNER JOIN public.base_application_codeset  acode on acode.id =  lt.viral_load_indication\n" +
//            "\t  WHERE lt.lab_test_id = 16 AND CAST(ls.date_sample_collected AS DATE) BETWEEN ?2 AND ?3\n" +
//            "\tAND  lt.viral_load_indication !=719\n" +
//            "\tAND sm. date_result_reported IS NOT NULL AND CAST(sm. date_result_reported AS DATE) <= ?3\n" +
//            "\tAND sm.result_reported is NOT NULL\n" +
//            "\t)as vl_result\n" +
//            "\tWHERE vl_result.rank2 = 1 AND vl_result.dateOfCurrentViralLoad <= ?3\n" +
//            "\tAND (vl_result.vlArchived = 0 OR vl_result.vlArchived is null)\n" +
//            "\tAND  vl_result.vlFacility = ?1\n" +
//            "\t),\n" +
//            "\tlabCD4 AS (SELECT * FROM (\n" +
//            "\tSELECT sm.patient_uuid AS cd4_person_uuid,  sm.result_reported as cd4Lb,sm.date_result_reported as dateOfCD4Lb, ROW_NUMBER () OVER (PARTITION BY sm.patient_uuid ORDER BY date_result_reported DESC) as rnk\n" +
//            "\tFROM public.laboratory_result  sm\n" +
//            "\tINNER JOIN public.laboratory_test  lt on sm.test_id = lt.id\n" +
//            "\tWHERE lt.lab_test_id IN (1, 50)\n" +
//            "\tAND sm. date_result_reported IS NOT NULL\n" +
//            "\tAND sm.archived = 0\n" +
//            "\tAND sm.facility_id = ?1\n" +
//            "\tAND CAST(sm.date_result_reported AS DATE) <= ?3\n" +
//            "\t )as cd4_result\n" +
//            "\tWHERE  cd4_result.rnk = 1\n" +
//            "\t),\n" +
//            "\ttb_sample_collection AS (SELECT sample.created_by,CAST(sample.date_sample_collected AS DATE) as dateOfTbSampleCollection, patient_uuid as personTbSample  FROM (\n" +
//            "\tSELECT llt.lab_test_name,sm.created_by, lt.viral_load_indication, sm.facility_id,sm.date_sample_collected, sm.patient_uuid, sm.archived, ROW_NUMBER () OVER (PARTITION BY sm.patient_uuid ORDER BY date_sample_collected DESC) as rnkk\n" +
//            "\tFROM public.laboratory_sample  sm\n" +
//            "\t  INNER JOIN public.laboratory_test lt ON lt.id = sm.test_id\n" +
//            "\t  INNER JOIN  laboratory_labtest llt on llt.id = lt.lab_test_id\n" +
//            "\tWHERE lt.lab_test_id IN (65, 66, 51, 64, 67, 72, 71, 86, 58, 73)\n" +
//            "\t AND sm.archived = 0 AND date_sample_collected IS NOT null\n" +
//            "\t AND sm.date_sample_collected <= ?3\n" +
//            "\t AND sm.facility_id = ?1\n" +
//            "\t )as sample\n" +
//            "\t WHERE sample.rnkk = 1\n" +
//            "\t),\n" +
//            "\tcurrent_tb_result AS (WITH tb_test as (SELECT personTbResult, dateofTbDiagnosticResultReceived, dateOfTbSampleCollected, tbDiagnosticResult,\n" +
//            "\tcoalesce(\n" +
//            "\tMAX(CASE WHEN lab_test_id = 66 THEN 'Chest X-ray' END) ,\n" +
//            "\tMAX(CASE WHEN lab_test_id = 65 THEN 'Gene Xpert' END) ,\n" +
//            "\tMAX(CASE WHEN lab_test_id = 51 THEN 'TB-LAM' END) ,\n" +
//            "\tMAX(CASE WHEN lab_test_id = 64 THEN 'AFB Smear Microscopy' END),\n" +
//            "\tMAX(CASE WHEN lab_test_id = 67 THEN 'Gene Xpert' END) ,\n" +
//            "\tMAX(CASE WHEN lab_test_id = 72 THEN 'TrueNAT' END) ,\n" +
//            "\tMAX(CASE WHEN lab_test_id = 71 THEN 'TB-LAM' END) ,\n" +
//            "\tMAX(CASE WHEN lab_test_id = 86 THEN 'Cobas' END) ,\n" +
//            "\tMAX(CASE WHEN lab_test_id = 73 THEN 'TB-LAMP' END) ,\n" +
//            "\tMAX(CASE WHEN lab_test_id = 58 THEN 'TB-LAM' END)\n" +
//            "\t) as tbDiagnosticTestType\n" +
//            "\t FROM (\n" +
//            "\tSELECT sm.patient_uuid as personTbResult, CASE WHEN (CAST(lr.date_result_reported AS DATE) > ?3 AND lr.result_reported IS NOT NULL) THEN NULL ELSE lr.result_reported END  as tbDiagnosticResult,\n" +
//            "\tCASE WHEN CAST(lr.date_result_reported AS DATE) > ?3 THEN NULL ELSE CAST(lr.date_result_reported AS DATE) END  as dateofTbDiagnosticResultReceived,cast(sm.date_sample_collected as date) AS dateOfTbSampleCollected,\n" +
//            "\tlt.lab_test_id, sm.date_sample_collected, ROW_NUMBER() OVER (PARTITION BY  sm.patient_uuid ORDER BY sm.date_sample_collected DESC) AS rnkkk\n" +
//            "\tFROM laboratory_sample sm\n" +
//            "\t INNER JOIN laboratory_test lt on lt.id = sm.test_id\n" +
//            "\t LEFT JOIN laboratory_result lr ON lt.id = lr.test_id\n" +
//            "\t WHERE lt.lab_test_id IN (65, 51, 64, 67, 72, 71, 86, 58, 73, 66) and sm.archived = 0 AND sm.date_sample_collected IS NOT NULL\n" +
//            "\t  AND sm.facility_id = ?1\n" +
//            "\t) AS tbSubQ where rnkkk = 1\n" +
//            "\tGROUP BY tbSubQ.personTbResult, tbSubQ.dateofTbDiagnosticResultReceived, tbSubQ.dateOfTbSampleCollected, tbDiagnosticResult)\n" +
//            "\tSELECT * FROM tb_test),\n" +
//            "\ttbTreatment AS (\n" +
//            "\tSELECT * FROM (SELECT\n" +
//            "\t COALESCE(NULLIF(CAST(data->'tbIptScreening'->>'treatementType' AS text), ''), '') as tbTreatementType,\n" +
//            "\t NULLIF(CAST(NULLIF(data->'tbIptScreening'->>'tbTreatmentStartDate', '') AS DATE), NULL) as tbTreatmentStartDate,\n" +
//            "\t CAST(data->'tbIptScreening'->>'treatmentOutcome' AS text) as tbTreatmentOutcome,\n" +
//            "\t NULLIF(CAST(NULLIF(data->'tbIptScreening'->>'completionDate', '') AS DATE), NULL) as tbCompletionDate,\n" +
//            "\t person_uuid as tbTreatmentPersonUuid,\n" +
//            "\t ROW_NUMBER() OVER ( PARTITION BY person_uuid ORDER BY date_of_observation DESC)\n" +
//            "\tFROM public.hiv_observation WHERE type = 'Chronic Care' AND date_of_observation BETWEEN ?2 AND ?3\n" +
//            "\tAND facility_id = ?1 and archived = 0\n" +
//            "\t) tbTreatment WHERE row_number = 1\n" +
//            "\tAND tbTreatmentStartDate IS NOT NULL),\n" +
//            "\ttbTreatmentNew AS (\n" +
//            "\tWITH tb_start AS (\n" +
//            "\tSELECT * FROM (\n" +
//            "\tSELECT\n" +
//            "\t person_uuid AS person_uuid,\n" +
//            "\tdate_of_observation as screeningDate,\n" +
//            "\t NULLIF(CAST(NULLIF(data->'tptMonitoring'->>'tbTreatmentStartDate' , '') AS DATE), NULL) AS tbTreatmentStartDate,\n" +
//            "\t data->'tbIptScreening'->>'tbTestResult' AS tbDiagnosticResult,\n" +
//            "\tdata->'tbIptScreening'->>'chestXrayResult' as chestXrayResult,\n" +
//            "\t data->'tbIptScreening'->>'diagnosticTestType' AS tbDiagnosticTestType,\n" +
//            "\tCOALESCE(NULLIF(data->'tptMonitoring'->>'tbType',''), NULLIF(data->'tbIptScreening'->>'tbType','')) AS tbTreatmentType,\n" +
//            "\tNULLIF(CAST(NULLIF(data->'tbIptScreening'->>'dateSpecimenSent', '') AS DATE), NULL) AS specimenSentDate,\n" +
//            "\tdata->'tbIptScreening'->>'status' as screeningStatus,\n" +
//            "\tdata->'tbIptScreening'->>'dateOfDiagnosticTest' as dateOfDiagnosticTest,\n" +
//            "\tdata->'tbIptScreening'->>'tbScreeningType' AS tbScreeningType, CAST(NULLIF(data->'tbIptScreening'->>'cadScore', '') AS INTEGER) AS cadScore,\n" +
//            "\tdata->'tptMonitoring'->>'clinicallyEvaulated' AS clinicallyEvaulated,\n" +
//            "\tdata->'tbIptScreening'->>'chestXrayDone' AS chestXrayDone,\n" +
//            "\tdata->'tbIptScreening'->>'chestXrayResultTest' AS chestXrayResultTest,\n" +
//            "\tdata->'tbIptScreening'->>'dateOfChestXrayResultTestDone' AS dateOfChestXrayResultTestDone,\n" +
//            "\tROW_NUMBER() OVER (PARTITION BY person_uuid ORDER BY date_of_observation DESC) as rnk3\n" +
//            "\tFROM\n" +
//            "\t hiv_observation\n" +
//            "\tWHERE archived = 0 AND date_of_observation BETWEEN ?2 AND ?3 AND\n" +
//            "\t (\n" +
//            "\t(data->'tbIptScreening'->>'status' LIKE '%Presumptive TB'\n" +
//            "\t or data->'tbIptScreening'->>'status' = 'No signs or symptoms of TB'))\n" +
//            "\t)  subTc WHERE rnk3 = 1 ),\n" +
//            "\ttb_completion AS (\n" +
//            "\tSELECT\n" +
//            "\t person_uuid AS person_uuid,\n" +
//            "\t NULLIF(CAST(NULLIF(data->'tbIptScreening'->>'completionDate', '') AS DATE), NULL)  AS completionDate,\n" +
//            "\t data->'tbIptScreening'->>'treatmentOutcome' AS treatmentOutcome\n" +
//            "\tFROM\n" +
//            "\t hiv_observation\n" +
//            "\tWHERE\n" +
//            "\t (data->'tbIptScreening'->>'treatmentOutcome' IS NOT NULL AND data->'tbIptScreening'->>'treatmentOutcome' != '')\n" +
//            "\tAND archived =0 )\n" +
//            "\tSELECT\n" +
//            "\tCOALESCE(ts.person_uuid, tc.person_uuid) AS person_uuid_tb,\n" +
//            "\tts.tbTreatmentStartDate,\n" +
//            "\tCOALESCE(ts.tbDiagnosticResult,ts.chestXrayResult) as tbDiagnosticResult,\n" +
//            "\tts.tbDiagnosticTestType,\n" +
//            "\tts.tbScreeningType,\n" +
//            "\tts.screeningStatus,\n" +
//            "\tts.tbTreatmentType,\n" +
//            "\tts.screeningDate,\n" +
//            "\tts.specimenSentDate,\n" +
//            "\tdateOfDiagnosticTest,\n" +
//            "\ttc.completionDate,\n" +
//            "\ttc.treatmentOutcome, ts.cadScore, ts.clinicallyEvaulated, ts.chestXrayDone, ts.chestXrayResultTest, ts.dateOfChestXrayResultTestDone\n" +
//            "\tFROM\n" +
//            "\ttb_start ts\n" +
//            "\tFULL OUTER JOIN\n" +
//            "\ttb_completion tc\n" +
//            "\tON\n" +
//            "\tts.person_uuid = tc.person_uuid  order by screeningDate desc\n" +
//            "\t),\n" +
//            "\tpharmacy_details_regimen AS (\n" +
//            "\t  select * from (\n" +
//            "\tselect *, ROW_NUMBER() OVER (PARTITION BY pr1.person_uuid40 ORDER BY pr1.lastPickupDate DESC) as rnk3\n" +
//            "\tfrom (\n" +
//            "\tSELECT p.person_uuid as person_uuid40, COALESCE(ds_model.display, p.dsd_model_type) as dsdModel, p.visit_date as lastPickupDate,\n" +
//            "\tr.description as currentARTRegimen, rt.description as currentRegimenLine,\n" +
//            "\tp.next_appointment as nextPickupDate,\n" +
//            "\tCAST(p.refill_period /30.0 AS DECIMAL(10,1)) AS monthsOfARVRefill\n" +
//            "\tfrom public.hiv_art_pharmacy p\n" +
//            "\t  INNER JOIN public.hiv_art_pharmacy_regimens pr\n" +
//            "\t ON pr.art_pharmacy_id = p.id\n" +
//            "\t  INNER JOIN public.hiv_regimen r on r.id = pr.regimens_id\n" +
//            "\t  INNER JOIN public.hiv_regimen_type rt on rt.id = r.regimen_type_id\n" +
//            "\tleft JOIN base_application_codeset ds_model on ds_model.code = p.dsd_model_type\n" +
//            "\tWHERE r.regimen_type_id in (1,2,3,4,14, 16)\n" +
//            "\t  AND  p.archived = 0\n" +
//            "\t  AND  p.facility_id = ?1\n" +
//            "\t  AND  p.visit_date >= ?2\n" +
//            "\t  AND  p.visit_date  <= ?3\n" +
//            "\t ) as pr1\n" +
//            "\t) as pr2\n" +
//            "\t  where pr2.rnk3 = 1\n" +
//            "\t),\n" +
//            "\tnegativeTbDiagnosticResults AS (\n" +
//            "\tSELECT sm.patient_uuid as personTbResult, CASE WHEN (CAST(lr.date_result_reported AS DATE) > ?3 AND lr.result_reported IS NOT NULL) THEN NULL ELSE lr.result_reported END  as tbDiagnosticResult,\n" +
//            "\tCASE WHEN CAST(lr.date_result_reported AS DATE) > ?3 THEN NULL ELSE CAST(lr.date_result_reported AS DATE) END  as dateofTbDiagnosticResultReceived,cast(sm.date_sample_collected as date) AS dateOfTbSampleCollected,\n" +
//            "\tlt.lab_test_id, sm.date_sample_collected, ROW_NUMBER() OVER (PARTITION BY  sm.patient_uuid ORDER BY sm.date_sample_collected DESC) AS rnkkk\n" +
//            "\tFROM laboratory_sample sm\n" +
//            "\t INNER JOIN laboratory_test lt on lt.id = sm.test_id\n" +
//            "\t LEFT JOIN laboratory_result lr ON lt.id = lr.test_id\n" +
//            "\t WHERE lt.lab_test_id IN (86, 65, 67, 64, 58, 51, 73, 72, 71) and sm.archived = 0 AND sm.date_sample_collected IS NOT NULL AND (lr.result_reported ILIKE '%negative%' OR lr.result_reported ILIKE '%MTB not detected%')\n" +
//            "\t),\n" +
//            "\t-- Peter Start\n" +
//            "\tpositiveTbDiagnosticResults AS (\n" +
//            "\t\tSELECT\n" +
//            "\t\t\tsm.patient_uuid as personTbResult,\n" +
//            "\t\t\tCASE WHEN (\n" +
//            "\t\t\t\t\tCAST(lr.date_result_reported AS DATE) > ?3 AND lr.result_reported IS NOT NULL\n" +
//            "\t\t\t\t) THEN NULL\n" +
//            "\t\t\t\tELSE lr.result_reported END as tbDiagnosticResult,\n" +
//            "\t\t\tCASE WHEN CAST(lr.date_result_reported AS DATE) > ?3 THEN NULL\n" +
//            "\t\t\t\tELSE CAST(lr.date_result_reported AS DATE) END as dateofTbDiagnosticResultReceived,\n" +
//            "\t\t\tcast(sm.date_sample_collected as date) AS dateOfTbSampleCollected,\n" +
//            "\t\t\tlt.lab_test_id,\n" +
//            "\t\t\tsm.date_sample_collected,\n" +
//            "\t\t\tROW_NUMBER() OVER (\n" +
//            "\t\t\t\tPARTITION BY sm.patient_uuid\n" +
//            "\t\t\t\tORDER BY\n" +
//            "\t\t\t\t\tsm.date_sample_collected DESC) AS rnkkk\n" +
//            "\t\tFROM\n" +
//            "\t\t\tlaboratory_sample sm\n" +
//            "\t\t\tINNER JOIN laboratory_test lt on lt.id = sm.test_id\n" +
//            "\t\t\tLEFT JOIN laboratory_result lr ON lt.id = lr.test_id\n" +
//            "\t\tWHERE\n" +
//            "\t\t\tlt.lab_test_id IN (86, 65, 67, 64, 58, 51, 73, 72, 71)\n" +
//            "\t\t\tand sm.archived = 0\n" +
//            "\t\t\tAND sm.date_sample_collected IS NOT NULL\n" +
//            "\t\t\tAND (\n" +
//            "\t\t\t\tlr.result_reported ILIKE '%MTB detected%'\n" +
//            "\t\t\t\tOR lr.result_reported ILIKE '%MTB trace RIF resistance indeterminate%'\n" +
//            "\t\t\t)\n" +
//            "\t),\n" +
//            "\t\tpharmacy_tpt_data AS (\n" +
//            "\t\tSELECT\n" +
//            "\t\t\tperson_uuid AS pharm_person_uuid,\n" +
//            "\t\t\tMAX(CASE WHEN h.ipt_type = 'IPT_TYPE_START_INITIATION' THEN visit_date END) AS pharm_tpt_initiation_date,\n" +
//            "\t\t\tMAX(visit_date) AS pharm_tpt_any_refill_date,\n" +
//            "\t\t\t\n" +
//            "\t\t\tMAX(CASE WHEN h.ipt_type = 'IPT_TYPE_START_INITIATION' AND h.ipt ->> 'drugName' = 'Isoniazid-(INH) 300mg' THEN visit_date END) AS pharm_6h_start_date,\n" +
//            "\t\t\tMAX(CASE WHEN h.ipt ->> 'drugName' = 'Isoniazid-(INH) 300mg' THEN visit_date END) AS pharm_6h_any_date,\n" +
//            "\t\t\t\n" +
//            "\t\t\tMAX(CASE WHEN h.ipt_type = 'IPT_TYPE_START_INITIATION' AND h.ipt ->> 'drugName' = 'Isoniazid and Rifapentine-(3HP)' THEN visit_date END) AS pharm_3hp_start_date,\n" +
//            "\t\t\tMAX(CASE WHEN h.ipt ->> 'drugName' = 'Isoniazid and Rifapentine-(3HP)' THEN visit_date END) AS pharm_3hp_any_date,\n" +
//            "\t\t\t\n" +
//            "\t\t\tMAX(CASE WHEN h.ipt_type = 'IPT_TYPE_START_INITIATION' AND h.ipt ->> 'drugName' = 'Isoniazid and Rifampicin-(3HR)' THEN visit_date END) AS pharm_3rh_start_date,\n" +
//            "\t\t\tMAX(CASE WHEN h.ipt ->> 'drugName' = 'Isoniazid and Rifampicin-(3HR)' THEN visit_date END) AS pharm_3rh_any_date\n" +
//            "\t\tFROM \n" +
//            "\t\t\tpublic.hiv_art_pharmacy h\n" +
//            "\t\tWHERE \n" +
//            "\t\t\th.archived = 0\n" +
//            "\t\t\tAND h.facility_id = ?1\n" +
//            "\t\t\tAND h.visit_date <= ?3\n" +
//            "\t\tGROUP BY\n" +
//            "\t\t\th.person_uuid\n" +
//            "\t),\n" +
//            "\n" +
//            "\t-- Peter End\n" +
//            "\teac as (SELECT * FROM (SELECT enrolledEac.facility_id, enrolledEac.person_uuid person_uuid50, enrolledEac.uuid,\n" +
//            "\tfirstEac.sessionDate dateOfCommencementOfEAC,\n" +
//            "\t(\n" +
//            "\tCASE WHEN eacSession.status = 'SIXTH EAC' THEN 5\n" +
//            "\t    WHEN eacSession.status = 'FIFTH EAC' THEN 4\n" +
//            "\t    WHEN (postEacVl.date_sample_collected IS NOT NULL AND postEacVl.date_sample_collected > thirdEac.sessionDate) OR eacSession.status = 'FOURTH EAC' THEN 3\n" +
//            "\t    WHEN eacSession.status = 'THIRD EAC' THEN 2\n" +
//            "\t    WHEN eacSession.status = 'SECOND EAC' THEN 1\n" +
//            "\t    WHEN eacSession.status = 'FIRST EAC' THEN 0\n" +
//            "\tEND) AS numberOfEACSessionCompleted,\n" +
//            "\t(CASE WHEN eacSession.status = 'SIXTH EAC' THEN COALESCE(fifthEac.sessionDate, fourthEac.sessionDate, thirdEac.sessionDate, secondEac.sessionDate, firstEac.sessionDate)\n" +
//            "\t    WHEN eacSession.status = 'FIFTH EAC' THEN COALESCE(fifthEac.sessionDate, fourthEac.sessionDate, thirdEac.sessionDate, secondEac.sessionDate, firstEac.sessionDate)\n" +
//            "\t    WHEN eacSession.status = 'FOURTH EAC' THEN COALESCE(postEacVl.date_sample_collected, fourthEac.sessionDate, thirdEac.sessionDate, secondEac.sessionDate, firstEac.sessionDate)\n" +
//            "\t    WHEN eacSession.status = 'THIRD EAC' THEN COALESCE(postEacVl.date_sample_collected, thirdEac.sessionDate, secondEac.sessionDate, firstEac.sessionDate)\n" +
//            "\t    WHEN eacSession.status = 'SECOND EAC' THEN  COALESCE(secondEac.sessionDate,firstEac.sessionDate)\n" +
//            "\t    WHEN eacSession.status = 'FIRST EAC' THEN NULL END) AS dateOfLastEACSessionCompleted,\n" +
//            "\tCOALESCE (fifthEac.sessionDate,sixthEac.sessionDate) dateOfExtendEACCompletion,\n" +
//            "\t(CASE WHEN postEacVl.date_sample_collected >= thirdEac.sessionDate  THEN postEacVl.date_sample_collected END) dateOfRepeatViralLoadEACSampleCollection, (CASE WHEN postEacVl.date_sample_collected >= thirdEac.sessionDate THEN postEacVl.result_reported END) repeatViralLoadResult,\n" +
//            "\t(CASE WHEN postEacVl.date_sample_collected >= thirdEac.sessionDate THEN postEacVl.date_result_reported END) dateOfRepeatViralLoadResult, eacSession.status, eacSession.eac_session_date,\n" +
//            "\tROW_NUMBER () OVER (PARTITION BY enrolledEac.person_uuid ORDER BY firstEac.sessionDate DESC) as rowkk\n" +
//            "\tFROM\n" +
//            "\thiv_eac enrolledEac\n" +
//            "\tINNER JOIN (\n" +
//            "\tSELECT person_uuid, eac_id, eac_session_date, status, ROW_NUMBER() OVER (PARTITION BY person_uuid ORDER BY eac_session_date DESC, eac_id) eacRank,\n" +
//            "\tCOUNT(*) OVER (PARTITION BY eac_id, person_uuid) AS eacCount\n" +
//            "\tFROM hiv_eac_session\n" +
//            "\tWHERE archived = 0 AND eac_session_date BETWEEN ?2 AND ?3\n" +
//            "\t) eacSession ON eacSession.eac_id = enrolledEac.uuid AND eacSession.eacRank = 1\n" +
//            "\tLEFT JOIN (\n" +
//            "\tSELECT person_uuid, eac_id, eac_session_date sessionDate, status FROM hiv_eac_session WHERE archived = 0 AND status = 'FIRST EAC'\n" +
//            "\t) firstEac ON firstEac.eac_id = eacSession.eac_id\n" +
//            "\tLEFT JOIN (\n" +
//            "\tSELECT person_uuid, eac_id, eac_session_date sessionDate, status FROM hiv_eac_session WHERE archived = 0 AND status = 'SECOND EAC'\n" +
//            "\t) secondEac ON secondEac.eac_id = eacSession.eac_id\n" +
//            "\tLEFT JOIN (\n" +
//            "\tSELECT person_uuid, eac_id, eac_session_date sessionDate, status FROM hiv_eac_session WHERE archived = 0 AND status = 'THIRD EAC'\n" +
//            "\t) thirdEac ON thirdEac.eac_id = eacSession.eac_id\n" +
//            "\tLEFT JOIN (\n" +
//            "\tSELECT person_uuid, eac_id, eac_session_date sessionDate, status FROM hiv_eac_session WHERE archived = 0 AND status = 'FOURTH EAC'\n" +
//            "\t) fourthEac ON fourthEac.eac_id = eacSession.eac_id\n" +
//            "\tLEFT JOIN (\n" +
//            "\tSELECT person_uuid, eac_id, eac_session_date sessionDate, status FROM hiv_eac_session WHERE archived = 0 AND status = 'FIFTH EAC'\n" +
//            "\t) fifthEac ON fifthEac.eac_id = eacSession.eac_id\n" +
//            "\tLEFT JOIN (\n" +
//            "\tSELECT person_uuid, eac_id, eac_session_date sessionDate, status FROM hiv_eac_session WHERE archived = 0 AND status = 'SIXTH EAC'\n" +
//            "\t) sixthEac ON sixthEac.eac_id = eacSession.eac_id\n" +
//            "\tLEFT JOIN (select * from(\n" +
//            "\tSELECT CAST(ls.date_sample_collected AS DATE ) AS date_sample_collected, ls.patient_uuid as patient_uuid , ls.facility_id as vlFacility, ls.archived as vlArchived, acode.display as viralLoadIndication,\n" +
//            "\tsm.result_reported as result_reported, CAST(sm.date_result_reported AS DATE) as date_result_reported,\n" +
//            "\tROW_NUMBER () OVER (PARTITION BY ls.patient_uuid ORDER BY ls.date_sample_collected DESC) as row\n" +
//            "\tFROM public.laboratory_sample  ls\n" +
//            "\tINNER JOIN public.laboratory_test  lt on ls.test_id = lt.id AND lt.archived = 0\n" +
//            "\tINNER JOIN public.base_application_codeset  acode on acode.id =  lt.viral_load_indication\n" +
//            "\tLEFT JOIN public.laboratory_result sm ON sm.test_id = ls.test_id AND sm.archived = 0\n" +
//            "\tWHERE  lt.lab_test_id = 16 AND ls.archived = 0 AND CAST(ls.date_sample_collected AS DATE) BETWEEN ?2 AND ?3\n" +
//            "\tAND  lt.viral_load_indication IN (302, 305, 304) AND (sm.date_result_reported IS NULL OR CAST(sm.date_result_reported AS DATE) <= ?3)\n" +
//            "\t) pe where row = 1\n" +
//            "\t) postEacVl ON postEacVl.patient_uuid = enrolledEac.person_uuid\n" +
//            "\tWHERE archived = 0 AND facility_id = ?1)finalEAC WHERE rowkk = 1),\n" +
//            "\tdsd1 as (\n" +
//            "\tselect person_uuid as person_uuid_dsd_1, dateOfDevolvement, modelDevolvedTo\n" +
//            "\tfrom (select d.person_uuid, d.date_devolved as dateOfDevolvement, bmt.display as modelDevolvedTo,\n" +
//            "\tROW_NUMBER() OVER (PARTITION BY d.person_uuid ORDER BY d.date_devolved ASC ) AS row from dsd_devolvement d\n" +
//            "\tleft join base_application_codeset bmt on bmt.code = d.dsd_type\n" +
//            "\twhere d.archived = 0 and d.date_devolved between  ?2 and ?3) d1 where row = 1),\n" +
//            "\tdsd2 as (\n" +
//            "\tselect d2.person_uuid as person_uuid_dsd_2, d2.dateOfCurrentDSD, d2.currentDSDModel, d2.dateReturnToSite, bac.display as currentDsdOutlet, dsdOutlet\n" +
//            "\tfrom (select d.person_uuid, d.date_devolved as dateOfCurrentDSD, bmt.display as currentDSDModel, d.date_return_to_site AS dateReturnToSite, outlet_name as dsdOutlet,\n" +
//            "\t ROW_NUMBER() OVER (PARTITION BY d.person_uuid ORDER BY d.date_devolved DESC ) AS row from dsd_devolvement d\n" +
//            "\tleft join base_application_codeset bmt on bmt.code = d.dsd_type\n" +
//            "\twhere d.archived = 0 and d.date_devolved between ?2 and ?3) d2\n" +
//            "\tleft join base_application_codeset bac on bac.code = d2.dsdOutlet where d2.row = 1),\n" +
//            "\tbiometric AS (\n" +
//            "\tSELECT\n" +
//            "\tDISTINCT ON (he.person_uuid) he.person_uuid AS person_uuid60,\n" +
//            "\tbiometric_count.enrollment_date AS dateBiometricsEnrolled,\n" +
//            "\tbiometric_count.count AS numberOfFingersCaptured,\n" +
//            "\trecapture_count.recapture_date AS dateBiometricsRecaptured,\n" +
//            "\trecapture_count.count AS numberOfFingersRecaptured,\n" +
//            "\tbst.biometric_status AS biometricStatus,\n" +
//            "\tbst.status_date\n" +
//            "\tFROM\n" +
//            "\thiv_enrollment_commencement he\n" +
//            "\tLEFT JOIN (SELECT  b.person_uuid, CASE WHEN COUNT(b.person_uuid) > 10 THEN 10 ELSE COUNT(b.person_uuid) END,\n" +
//            "\tMAX(enrollment_date) enrollment_date\n" +
//            "\t  FROM\n" +
//            "\tbiometric b\n" +
//            "\t  WHERE archived = 0 AND (recapture = 0 or recapture is null)\n" +
//            "\t  GROUP BY b.person_uuid\n" +
//            "\t) biometric_count ON biometric_count.person_uuid = he.person_uuid\n" +
//            "\tLEFT JOIN (\n" +
//            "\tSELECT b.person_uuid, max_capture.max_capture_date AS recapture_date, b.recapture,\n" +
//            "\t CASE WHEN COUNT(b.person_uuid) > 10 THEN 10 ELSE COUNT(b.person_uuid) END\n" +
//            "\tFROM biometric b\n" +
//            "\tLEFT JOIN (select person_uuid,max(enrollment_date) max_capture_date from biometric group by person_uuid) max_capture\n" +
//            "\tON b.person_uuid=max_capture.person_uuid\n" +
//            "\twhere b.enrollment_date=max_capture.max_capture_date AND b.archived=0 AND b.recapture !=0 and b.recapture is NOT null\n" +
//            "\tgroup by 1,2,3\n" +
//            "\torder by b.person_uuid\n" +
//            "\t) recapture_count ON recapture_count.person_uuid = he.person_uuid\n" +
//            "\tLEFT JOIN (\n" +
//            "\tSELECT DISTINCT ON (person_id) person_id, biometric_status,\n" +
//            "\tMAX(status_date) OVER (PARTITION BY person_id ORDER BY status_date DESC) AS status_date\n" +
//            "\tFROM hiv_status_tracker\n" +
//            "\tWHERE archived=0 AND facility_id=?1\n" +
//            "\t) bst ON bst.person_id = he.person_uuid\n" +
//            "\tWHERE he.archived = 0),\n" +
//            "\tcurrent_regimen AS (SELECT DISTINCT ON (regiment_table.person_uuid) regiment_table.person_uuid AS person_uuid70,\n" +
//            "\t start_or_regimen AS dateOfCurrentRegimen,\n" +
//            "\t regiment_table.max_visit_date,\n" +
//            "\t regiment_table.regimen\n" +
//            "\t  FROM\n" +
//            "\t (SELECT MIN(visit_date) start_or_regimen, MAX(visit_date) max_visit_date, regimen, person_uuid\n" +
//            "\t FROM\n" +
//            "\t  ( SELECT hap.id, hap.person_uuid, hap.visit_date, hivreg.description AS regimen, ROW_NUMBER() OVER(ORDER BY person_uuid, visit_date) rn1,\n" +
//            "\tROW_NUMBER() OVER(PARTITION BY hivreg.description ORDER BY person_uuid, visit_date) rn2\n" +
//            "\t FROM\n" +
//            "\tpublic.hiv_art_pharmacy AS hap\n" +
//            "\t  INNER JOIN (SELECT\n" +
//            "\t MAX(hapr.id) AS id,\n" +
//            "\t art_pharmacy_id,\n" +
//            "\t regimens_id,\n" +
//            "\t hr.description\n" +
//            "\t  FROM\n" +
//            "\t public.hiv_art_pharmacy_regimens AS hapr\n" +
//            "\tINNER JOIN hiv_regimen AS hr ON hapr.regimens_id = hr.id\n" +
//            "\t  WHERE\n" +
//            "\thr.regimen_type_id IN (1,2,3,4,14, 16)\n" +
//            "\t  GROUP BY\n" +
//            "\t art_pharmacy_id, regimens_id, hr.description ) AS hapr ON hap.id = hapr.art_pharmacy_id and hap.archived=0\n" +
//            "\t  INNER JOIN hiv_regimen AS hivreg ON hapr.regimens_id = hivreg.id\n" +
//            "\t  INNER JOIN hiv_regimen_type AS hivregtype ON hivreg.regimen_type_id = hivregtype.id\n" +
//            "\t  AND hivreg.regimen_type_id IN (1,2,3,4,14,16) AND hap.visit_date BETWEEN ?2 AND ?3\n" +
//            "\t ORDER BY person_uuid, visit_date) t\n" +
//            "\tGROUP BY person_uuid, regimen, rn1 - rn2 ORDER BY\n" +
//            "\t  MIN(visit_date)\n" +
//            "\t ) AS regiment_table\n" +
//            "\tINNER JOIN (\n" +
//            "\tSELECT\n" +
//            "\t  DISTINCT MAX(visit_date) AS max_visit_date,\n" +
//            "\t person_uuid\n" +
//            "\tFROM hiv_art_pharmacy hap\n" +
//            "\tINNER JOIN hiv_art_pharmacy_regimens hapr ON hapr.art_pharmacy_id = hap.id\n" +
//            "\tINNER JOIN hiv_regimen AS hr ON hapr.regimens_id = hr.id\n" +
//            "\tWHERE hr.regimen_type_id IN (1,2,3,4,14, 16) AND hap.archived = 0 AND hap.visit_date BETWEEN ?2 AND ?3\n" +
//            "\tGROUP BY\n" +
//            "\t  person_uuid\n" +
//            "\t ) AS hap ON regiment_table.person_uuid = hap.person_uuid\n" +
//            "\t  WHERE\n" +
//            "\tregiment_table.max_visit_date = hap.max_visit_date\n" +
//            "\t  GROUP BY\n" +
//            "\t regiment_table.person_uuid,\n" +
//            "\t regiment_table.regimen,\n" +
//            "\t regiment_table.max_visit_date,\n" +
//            "\t start_or_regimen),\n" +
//            "\tiptNew AS (WITH tpt_completed AS (\n" +
//            "\tSELECT * FROM (\n" +
//            "\tSELECT person_uuid AS person_uuid, data->'tptMonitoring'->>'endedTpt' AS endedTpt, NULLIF(CAST(NULLIF(data->'tptMonitoring'->>'dateTptEnded', '') AS DATE), NULL) AS tptCompletionDate,\n" +
//            "\t data->'tptMonitoring'->>'outComeOfIpt' AS tptCompletionStatus, data->'tbIptScreening'->>'outcome' AS completion_tptPreventionOutcome,\n" +
//            "\t ROW_NUMBER () OVER (PARTITION BY person_uuid ORDER BY date_of_observation  DESC) rowNum\n" +
//            "\tFROM hiv_observation\n" +
//            "\tWHERE data->'tptMonitoring'->>'endedTpt' = 'Yes' AND data->'tbIptScreening'->>'outcome' IS NOT NULL AND data->'tbIptScreening'->>'outcome' != '' AND data->'tptMonitoring'->>'outComeOfIpt' IS NOT NULL AND data->'tptMonitoring'->>'outComeOfIpt' !=''\n" +
//            "\t AND archived = 0 ) subTc WHERE rowNum = 1\n" +
//            "\t),\n" +
//            "\tpt_screened AS (SELECT person_uuid AS person_uuid, data->'tptMonitoring'->>'tptRegimen' AS tptType, NULLIF(CAST(NULLIF(data->'tptMonitoring'->>'dateTptStarted', '') AS DATE), NULL) AS tptStartDate,\n" +
//            "\t data->'tptMonitoring'->>'eligibilityTpt' AS eligibilityTpt\n" +
//            "\tFROM hiv_observation\n" +
//            "\tWHERE (data->'tptMonitoring'->>'eligibilityTpt' IS NOT NULL AND  data->'tptMonitoring'->>'eligibilityTpt' != '')\n" +
//            "\t AND (data->'tbIptScreening'->>'outcome' != 'Currently on TPT') )\n" +
//            "\tSELECT COALESCE(tc.person_uuid, ts.person_uuid) AS person_uuid, ts.tptType, ts.tptStartDate, ts.eligibilityTpt, tc.endedTpt, tc.tptCompletionDate, tc.tptCompletionStatus\n" +
//            "\tFROM\n" +
//            "\tpt_screened ts\n" +
//            "\tFULL OUTER JOIN\n" +
//            "\ttpt_completed tc\n" +
//            "\tON\n" +
//            "\tts.person_uuid = tc.person_uuid),\n" +
//            "\tipt as (\n" +
//            "\twith ipt_c as ( select person_uuid, date_completed as iptCompletionDate, iptCompletionStatus from (\n" +
//            "\tselect person_uuid, cast(ipt->>'dateCompleted' as date) as date_completed,\n" +
//            "\tCOALESCE(NULLIF(CAST(ipt->>'completionStatus' AS text), ''), '') AS iptCompletionStatus,\n" +
//            "\trow_number () over (partition by person_uuid order by cast(ipt->>'dateCompleted' as date) desc) as rnk\n" +
//            "\tfrom hiv_art_pharmacy where (ipt->>'dateCompleted' is not null and ipt->>'dateCompleted' != 'null' and ipt->>'dateCompleted' != '' AND TRIM(ipt->>'dateCompleted') <> '')\n" +
//            "\tand archived = 0 AND ipt->>'completionStatus' != '' AND ipt->>'completionStatus' != 'null' AND ipt->>'completionStatus' <> '') ic where ic.rnk = 1),\n" +
//            "\tipt_s as (SELECT person_uuid, visit_date as dateOfIptStart, regimen_name as iptType\n" +
//            "\tFROM (SELECT h.person_uuid, h.visit_date, CAST(pharmacy_object ->> 'regimenName' AS VARCHAR) AS regimen_name,\n" +
//            "\tROW_NUMBER() OVER (PARTITION BY h.person_uuid ORDER BY h.visit_date ASC) AS rnk\n" +
//            "\tFROM hiv_art_pharmacy h\n" +
//            "\tINNER JOIN jsonb_array_elements(h.extra -> 'regimens') WITH ORDINALITY p(pharmacy_object) ON TRUE\n" +
//            "\tINNER JOIN hiv_regimen hr ON hr.description = CAST(p.pharmacy_object ->> 'regimenName' AS VARCHAR)\n" +
//            "\tINNER JOIN hiv_regimen_type hrt ON hrt.id = hr.regimen_type_id  AND hrt.id IN (15, 9) AND hrt.id NOT IN (1,2,3,4,14, 16)\n" +
//            "\tWHERE hrt.id IN (15, 9) AND h.archived = 0 AND hr.description ILIKE '%Isoniazid%'\n" +
//            "\t) AS ic WHERE ic.rnk = 1 ),\n" +
//            "\tipt_c_cs as (\n" +
//            "\tSELECT person_uuid, iptStartDate, iptCompletionSCS, iptCompletionDSC\n" +
//            "\tFROM ( SELECT person_uuid,  CASE WHEN (data->'tbIptScreening'->>'dateTPTStart') IS NULL OR (data->'tbIptScreening'->>'dateTPTStart') = ''\n" +
//            "\tOR (data->'tbIptScreening'->>'dateTPTStart') = ' '  THEN NULL ELSE CAST((data->'tbIptScreening'->>'dateTPTStart') AS DATE) END as iptStartDate,\n" +
//            "\tdata->'tptMonitoring'->>'outComeOfIpt' as iptCompletionSCS,\n" +
//            "\tCASE WHEN (data->'tptMonitoring'->>'date') = 'null' OR (data->'tptMonitoring'->>'date') = '' OR (data->'tptMonitoring'->>'date') = ' '  THEN NULL\n" +
//            "\t ELSE cast(data->'tptMonitoring'->>'date' as date)  END as iptCompletionDSC, ROW_NUMBER() OVER (PARTITION BY person_uuid ORDER BY\n" +
//            "\t CASE WHEN (data->'tptMonitoring'->>'date') = 'null' OR (data->'tptMonitoring'->>'date') = '' OR (data->'tptMonitoring'->>'date') = ' '  THEN NULL ELSE cast(data->'tptMonitoring'->>'date' as date) END  DESC) AS ipt_c_sc_rnk\n" +
//            "\tFROM hiv_observation\n" +
//            "\tWHERE type = 'Chronic Care'\n" +
//            "\tAND archived = 0\n" +
//            "\tAND (data->'tptMonitoring'->>'date') IS NOT NULL\n" +
//            "\tAND (data->'tptMonitoring'->>'date') != 'null'\n" +
//            "\t) AS ipt_ccs\n" +
//            "\tWHERE ipt_c_sc_rnk = 1)\n" +
//            "\tselect ipt_s.person_uuid as personuuid80, (CASE WHEN coalesce(ipt_c_cs.iptCompletionDSC, ipt_c.iptCompletionDate) > ?3 THEN NULL ELSE coalesce(ipt_c_cs.iptCompletionDSC, ipt_c.iptCompletionDate) END) as iptCompletionDate,\n" +
//            "\t(CASE WHEN coalesce(ipt_c_cs.iptCompletionDSC, ipt_c.iptCompletionDate) > ?3 THEN NULL ELSE coalesce(ipt_c_cs.iptCompletionSCS, ipt_c.iptCompletionStatus) END) as iptCompletionStatus, COALESCE(ipt_s.dateOfIptStart, ipt_c_cs.iptStartDate) AS dateOfIptStart, ipt_s.iptType\n" +
//            "\tfrom ipt_s\n" +
//            "\tleft join ipt_c on ipt_s.person_uuid = ipt_c.person_uuid\n" +
//            "\tleft join ipt_c_cs on ipt_s.person_uuid = ipt_c_cs.person_uuid ),\n" +
//            "\tipt_s as ( SELECT person_uuid, visit_date as dateOfIptStart, regimen_name as iptType\n" +
//            "\tFROM ( SELECT h.person_uuid, h.visit_date, CAST(pharmacy_object ->> 'regimenName' AS VARCHAR) AS regimen_name,\n" +
//            "\tROW_NUMBER() OVER (PARTITION BY h.person_uuid ORDER BY h.visit_date ASC) AS rnk\n" +
//            "\tFROM hiv_art_pharmacy h\n" +
//            "\tINNER JOIN jsonb_array_elements(h.extra -> 'regimens') WITH ORDINALITY p(pharmacy_object) ON TRUE\n" +
//            "\tINNER JOIN hiv_regimen hr ON hr.description = CAST(p.pharmacy_object ->> 'regimenName' AS VARCHAR)\n" +
//            "\tINNER JOIN hiv_regimen_type hrt ON hrt.id = hr.regimen_type_id  AND hrt.id IN (15) AND hrt.id NOT IN (1,2,3,4,14, 16)\n" +
//            "\tWHERE hrt.id IN (15) AND h.archived = 0 AND hr.description ILIKE '%Isoniazid%'\n" +
//            "\t) AS ic WHERE ic.rnk = 1 ),\n" +
//            "\t cervical_cancer AS (select * from (select  ho.person_uuid AS person_uuid90, ho.date_of_observation AS dateOfCervicalCancerScreening,\n" +
//            "\tho.data ->> 'screenTreatmentMethodDate' AS treatmentMethodDate,cc_type.display AS cervicalCancerScreeningType,\n" +
//            "\t-- Peter Start\n" +
//            "\tcc_type.code AS cervicalCancerScreeningTypeCode,\n" +
//            "\tcc_trtm.code AS cervicalCancerTreatmentScreenedCode,\n" +
//            "\t-- Peter End\n" +
//            "\tcc_method.display AS cervicalCancerScreeningMethod, cc_trtm.display AS cervicalCancerTreatmentScreened,\n" +
//            "\tcc_result.display AS resultOfCervicalCancerScreening,\n" +
//            "\tROW_NUMBER() OVER (PARTITION BY ho.person_uuid ORDER BY ho.date_of_observation DESC) AS row\n" +
//            "\tfrom hiv_observation ho\n" +
//            "\tLEFT JOIN base_application_codeset cc_type ON cc_type.code = CAST(ho.data ->> 'screenType' AS VARCHAR)\n" +
//            "\t LEFT JOIN base_application_codeset cc_method ON cc_method.code = CAST(ho.data ->> 'screenMethod' AS VARCHAR)\n" +
//            "\t LEFT JOIN base_application_codeset cc_result ON cc_result.code = CAST(ho.data ->> 'screeningResult' AS VARCHAR)\n" +
//            "\t LEFT JOIN base_application_codeset cc_trtm ON cc_trtm.code = CAST(ho.data ->> 'screenTreatment' AS VARCHAR)\n" +
//            "\twhere ho.archived = 0 and type = 'Cervical cancer') as cc where row = 1),\n" +
//            "\tprevious_previous AS (SELECT person_uuid AS prePrePersonUuid,\n" +
//            "\t (CASE\n" +
//            "\tWHEN hiv_status ILIKE '%DEATH%' OR hiv_status ILIKE '%Died%' THEN 'Died'\n" +
//            "\tWHEN( status_date > maxdate AND (hiv_status ILIKE '%stop%' OR hiv_status ILIKE '%out%' OR hiv_status ILIKE '%Invalid %' OR hiv_status ILIKE '%ART Transfer In%'))\n" +
//            "\t THEN hiv_status\n" +
//            "\tELSE status\n" +
//            "\tEND) AS status,\n" +
//            "\t (CASE\n" +
//            "\tWHEN hiv_status ILIKE '%DEATH%' OR hiv_status ILIKE '%Died%'  THEN status_date\n" +
//            "\tWHEN(status_date > maxdate AND (hiv_status ILIKE '%stop%' OR hiv_status ILIKE '%out%' OR hiv_status ILIKE '%Invalid %' OR hiv_status ILIKE '%ART Transfer In%')) THEN status_date\n" +
//            "\tELSE visit_date\n" +
//            "\tEND\n" +
//            "\t) AS status_date,\n" +
//            "\t cause_of_death, va_cause_of_death\n" +
//            "\t FROM (\n" +
//            "\tSELECT\n" +
//            "\t  pharmacy.person_uuid,\n" +
//            "\t  pharmacy.visit_date maxdate,\n" +
//            "\t  stat.hiv_status,\n" +
//            "\t  stat.cause_of_death,\n" +
//            "\t  stat.va_cause_of_death,\n" +
//            "\t  stat.status_date,\n" +
//            "\t(CASE\n" +
//            "\t  WHEN pharmacy.visit_date + pharmacy.refill_period + INTERVAL '29 day' <= ?5 THEN 'IIT'\n" +
//            "\t  ELSE 'Active'\n" +
//            "\t  END\n" +
//            "\t) status,\n" +
//            "\t (CASE\n" +
//            "\t  WHEN pharmacy.visit_date + pharmacy.refill_period + INTERVAL '29 day' <= ?5 THEN pharmacy.visit_date + pharmacy.refill_period + INTERVAL '29 day'\n" +
//            "\t  ELSE pharmacy.visit_date\n" +
//            "\t  END) AS visit_date\n" +
//            "\tFROM (\n" +
//            "\t  SELECT ph.person_uuid, ph.visit_date, ph.refill_period,ROW_NUMBER() OVER (PARTITION BY ph.person_uuid ORDER BY ph.visit_date DESC ) AS rn\n" +
//            "\t  FROM hiv_art_pharmacy ph\n" +
//            "\t  INNER JOIN hiv_enrollment_commencement h ON h.person_uuid = ph.person_uuid AND h.archived = 0\n" +
//            "\t  INNER JOIN public.hiv_art_pharmacy_regimens pr ON pr.art_pharmacy_id = ph.id\n" +
//            "\t  INNER JOIN public.hiv_regimen r ON r.id = pr.regimens_id\n" +
//            "\t  INNER JOIN public.hiv_regimen_type rt ON rt.id = r.regimen_type_id\n" +
//            "\t  WHERE r.regimen_type_id IN (1,2,3,4,14,16) AND ph.archived = 0\n" +
//            "\t    AND ph.visit_date <= ?5\n" +
//            "\t) AS pharmacy\n" +
//            "\tLEFT JOIN (\n" +
//            "\t  SELECT\n" +
//            "\t    status.person_id, status.status_date, status.hiv_status, status.cause_of_death, status.va_cause_of_death\n" +
//            "\t  FROM (\n" +
//            "\t    SELECT\n" +
//            "\t      hst.person_id, hst.status_date, hst.hiv_status, hst.cause_of_death,\n" +
//            "\t      hst.va_cause_of_death,ROW_NUMBER() OVER (PARTITION BY hst.person_id ORDER BY hst.status_date DESC ) AS rn\n" +
//            "\t    FROM hiv_status_tracker hst\n" +
//            "\t    WHERE hst.archived = 0\n" +
//            "\t      AND hst.status_date <=?5\n" +
//            "\t  ) AS status\n" +
//            "\t  WHERE status.rn = 1\n" +
//            "\t) AS stat\n" +
//            "\t  ON stat.person_id = pharmacy.person_uuid\n" +
//            "\tWHERE pharmacy.rn = 1) statuss),\n" +
//            "\tprevious AS (SELECT person_uuid AS prePersonUuid,\n" +
//            "\t (CASE\n" +
//            "\tWHEN hiv_status ILIKE '%DEATH%' OR hiv_status ILIKE '%Died%' THEN 'Died'\n" +
//            "\tWHEN( status_date > maxdate AND (hiv_status ILIKE '%stop%' OR hiv_status ILIKE '%out%' OR hiv_status ILIKE '%Invalid %' OR hiv_status ILIKE '%ART Transfer In%'))\n" +
//            "\t THEN hiv_status\n" +
//            "\tELSE status\n" +
//            "\tEND) AS status,\n" +
//            "\t (CASE\n" +
//            "\tWHEN hiv_status ILIKE '%DEATH%' OR hiv_status ILIKE '%Died%'  THEN status_date\n" +
//            "\tWHEN(status_date > maxdate AND (hiv_status ILIKE '%stop%' OR hiv_status ILIKE '%out%' OR hiv_status ILIKE '%Invalid %' OR hiv_status ILIKE '%ART Transfer In%')) THEN status_date\n" +
//            "\tELSE visit_date\n" +
//            "\tEND\n" +
//            "\t) AS status_date,\n" +
//            "\t cause_of_death, va_cause_of_death\n" +
//            "\t FROM (\n" +
//            "\tSELECT\n" +
//            "\t  pharmacy.person_uuid,\n" +
//            "\t  pharmacy.visit_date maxdate,\n" +
//            "\t  stat.hiv_status,\n" +
//            "\t  stat.cause_of_death,\n" +
//            "\t  stat.va_cause_of_death,\n" +
//            "\t  stat.status_date,\n" +
//            "\t(CASE\n" +
//            "\t  WHEN pharmacy.visit_date + pharmacy.refill_period + INTERVAL '29 day' <= ?4 THEN 'IIT'\n" +
//            "\t  ELSE 'Active'\n" +
//            "\t  END\n" +
//            "\t) status,\n" +
//            "\t (CASE\n" +
//            "\t  WHEN pharmacy.visit_date + pharmacy.refill_period + INTERVAL '29 day' <= ?4 THEN pharmacy.visit_date + pharmacy.refill_period + INTERVAL '29 day'\n" +
//            "\t  ELSE pharmacy.visit_date\n" +
//            "\t  END) AS visit_date\n" +
//            "\tFROM (\n" +
//            "\t  SELECT ph.person_uuid, ph.visit_date, ph.refill_period,ROW_NUMBER() OVER (PARTITION BY ph.person_uuid ORDER BY ph.visit_date DESC ) AS rn\n" +
//            "\t  FROM hiv_art_pharmacy ph\n" +
//            "\t  INNER JOIN hiv_enrollment_commencement h ON h.person_uuid = ph.person_uuid AND h.archived = 0\n" +
//            "\t  INNER JOIN public.hiv_art_pharmacy_regimens pr ON pr.art_pharmacy_id = ph.id\n" +
//            "\t  INNER JOIN public.hiv_regimen r ON r.id = pr.regimens_id\n" +
//            "\t  INNER JOIN public.hiv_regimen_type rt ON rt.id = r.regimen_type_id\n" +
//            "\t  WHERE r.regimen_type_id IN (1,2,3,4,14,16) AND ph.archived = 0\n" +
//            "\t    AND ph.visit_date <= ?4\n" +
//            "\t) AS pharmacy\n" +
//            "\tLEFT JOIN (\n" +
//            "\t  SELECT\n" +
//            "\t    status.person_id, status.status_date, status.hiv_status, status.cause_of_death, status.va_cause_of_death\n" +
//            "\t  FROM (\n" +
//            "\t    SELECT\n" +
//            "\t      hst.person_id, hst.status_date, hst.hiv_status, hst.cause_of_death,\n" +
//            "\t      hst.va_cause_of_death,ROW_NUMBER() OVER (PARTITION BY hst.person_id ORDER BY hst.status_date DESC ) AS rn\n" +
//            "\t    FROM hiv_status_tracker hst\n" +
//            "\t    WHERE hst.archived = 0\n" +
//            "\t      AND hst.status_date <= ?4\n" +
//            "\t  ) AS status\n" +
//            "\t  WHERE status.rn = 1\n" +
//            "\t) AS stat\n" +
//            "\t  ON stat.person_id = pharmacy.person_uuid\n" +
//            "\tWHERE pharmacy.rn = 1) statuss),\n" +
//            "\tcurrent_status AS (SELECT person_uuid AS cuPersonUuid,\n" +
//            "\t (CASE\n" +
//            "\tWHEN hiv_status ILIKE '%DEATH%' OR hiv_status ILIKE '%Died%' THEN 'Died'\n" +
//            "\tWHEN( status_date >= maxdate AND (hiv_status ILIKE '%stop%' OR hiv_status ILIKE '%out%' OR hiv_status ILIKE '%Invalid %' OR hiv_status ILIKE '%ART Transfer In%'))\n" +
//            "\t THEN hiv_status\n" +
//            "\tELSE status\n" +
//            "\tEND) AS status,\n" +
//            "\t (CASE\n" +
//            "\tWHEN hiv_status ILIKE '%DEATH%' OR hiv_status ILIKE '%Died%'  THEN status_date\n" +
//            "\tWHEN(status_date >= maxdate AND (hiv_status ILIKE '%stop%' OR hiv_status ILIKE '%out%' OR hiv_status ILIKE '%Invalid %' OR hiv_status ILIKE '%ART Transfer In%')) THEN status_date\n" +
//            "\tELSE visit_date\n" +
//            "\tEND\n" +
//            "\t) AS status_date,\n" +
//            "\t cause_of_death, va_cause_of_death\n" +
//            "\t FROM (\n" +
//            "\tSELECT\n" +
//            "\t  pharmacy.person_uuid,\n" +
//            "\t  pharmacy.visit_date maxdate,\n" +
//            "\t  stat.hiv_status,\n" +
//            "\t  stat.cause_of_death,\n" +
//            "\t  stat.va_cause_of_death,\n" +
//            "\t  stat.status_date,\n" +
//            "\t(CASE\n" +
//            "\t  WHEN pharmacy.visit_date + pharmacy.refill_period + INTERVAL '29 day' <= ?3 THEN 'IIT'\n" +
//            "\t  ELSE 'Active'\n" +
//            "\t  END\n" +
//            "\t) status,\n" +
//            "\t (CASE\n" +
//            "\t  WHEN pharmacy.visit_date + pharmacy.refill_period + INTERVAL '29 day' <= ?3 THEN pharmacy.visit_date + pharmacy.refill_period + INTERVAL '29 day'\n" +
//            "\t  ELSE pharmacy.visit_date\n" +
//            "\t  END) AS visit_date\n" +
//            "\tFROM (\n" +
//            "\t  SELECT ph.person_uuid, ph.visit_date, ph.refill_period,ROW_NUMBER() OVER (PARTITION BY ph.person_uuid ORDER BY ph.visit_date DESC ) AS rn\n" +
//            "\t  FROM hiv_art_pharmacy ph\n" +
//            "\t  INNER JOIN hiv_enrollment_commencement h ON h.person_uuid = ph.person_uuid AND h.archived = 0\n" +
//            "\t  INNER JOIN public.hiv_art_pharmacy_regimens pr ON pr.art_pharmacy_id = ph.id\n" +
//            "\t  INNER JOIN public.hiv_regimen r ON r.id = pr.regimens_id\n" +
//            "\t  INNER JOIN public.hiv_regimen_type rt ON rt.id = r.regimen_type_id\n" +
//            "\t  WHERE r.regimen_type_id IN (1,2,3,4,14,16) AND ph.archived = 0\n" +
//            "\t    AND ph.visit_date <= ?3\n" +
//            "\t) AS pharmacy\n" +
//            "\tLEFT JOIN (\n" +
//            "\t  SELECT\n" +
//            "\t    status.person_id, status.status_date, status.hiv_status, status.cause_of_death, status.va_cause_of_death\n" +
//            "\t  FROM (\n" +
//            "\t    SELECT\n" +
//            "\t      hst.person_id, hst.status_date, hst.hiv_status, hst.cause_of_death,\n" +
//            "\t      hst.va_cause_of_death,ROW_NUMBER() OVER (PARTITION BY hst.person_id ORDER BY hst.status_date DESC ) AS rn\n" +
//            "\t    FROM hiv_status_tracker hst\n" +
//            "\t    WHERE hst.archived = 0\n" +
//            "\t      AND hst.status_date <= ?3\n" +
//            "\t  ) AS status\n" +
//            "\t  WHERE status.rn = 1\n" +
//            "\t) AS stat\n" +
//            "\t  ON stat.person_id = pharmacy.person_uuid\n" +
//            "\tWHERE pharmacy.rn = 1) statuss\n" +
//            "\t),\n" +
//            "\tnaive_vl_data AS (SELECT pp.uuid AS nvl_person_uuid, EXTRACT(YEAR FROM AGE(?3, pp.date_of_birth) ) as age, ph.visit_date, ph.regimen\n" +
//            "\t  FROM patient_person pp\n" +
//            "\t INNER JOIN (SELECT DISTINCT * FROM (SELECT pharm.*,\n" +
//            "\t ROW_NUMBER() OVER (PARTITION BY pharm.person_uuid ORDER BY pharm.visit_date DESC)\n" +
//            "\t FROM\n" +
//            "\t(SELECT DISTINCT * FROM hiv_art_pharmacy hap\n" +
//            "\t  INNER JOIN hiv_art_pharmacy_regimens hapr\n" +
//            "\t  INNER JOIN hiv_regimen hr ON hr.id=hapr.regimens_id\n" +
//            "\t  INNER JOIN hiv_regimen_type hrt ON hrt.id=hr.regimen_type_id\n" +
//            "\t  INNER JOIN hiv_regimen_resolver hrr ON hrr.regimensys=hr.description\n" +
//            "\t ON hapr.art_pharmacy_id=hap.id\n" +
//            "\t WHERE hap.archived=0 AND hrt.id IN (1,2,3,4,14, 16) AND hap.facility_id = ?1 ) pharm\n" +
//            "\t)ph WHERE ph.row_number=1\n" +
//            "\t  )ph ON ph.person_uuid=pp.uuid\n" +
//            "\t  WHERE pp.uuid NOT IN (\n" +
//            "\t SELECT patient_uuid FROM (\n" +
//            "\t SELECT COUNT(ls.patient_uuid), ls.patient_uuid FROM laboratory_sample ls\n" +
//            "\t  INNER JOIN laboratory_test lt ON lt.id=ls.test_id AND lt.lab_test_id=16\n" +
//            "\t WHERE ls.archived=0 AND ls.facility_id=?1\n" +
//            "\t GROUP BY ls.patient_uuid)t )\n" +
//            "\t),\n" +
//            "\tcrytococal_antigen as (\n" +
//            "\t select * from\n" +
//            "\t(select DISTINCT ON (lr.patient_uuid) lr.patient_uuid as personuuid12,\n" +
//            "\t CAST(lr.date_result_reported AS DATE) AS dateOfLastCrytococalAntigen,\n" +
//            "\t lr.result_reported AS lastCrytococalAntigen ,\n" +
//            "\t ROW_NUMBER() OVER (\n" +
//            "\tPARTITION BY lr.patient_uuid\n" +
//            "\tORDER BY\n" +
//            "\tlr.date_result_reported DESC\n" +
//            "\t ) as rowNum\n" +
//            "\t from\n" +
//            "\t public.laboratory_test lt\n" +
//            "\t inner join laboratory_result lr on lr.test_id = lt.id\n" +
//            "\t where\n" +
//            "\t lab_test_id = 52 OR lab_test_id = 69 OR lab_test_id = 70\n" +
//            "\t AND lr.date_result_reported IS NOT NULL\n" +
//            "\t AND lr.date_result_reported <= ?3\n" +
//            "\t AND lr.date_result_reported >= ?2\n" +
//            "\t AND lr.result_reported is NOT NULL\n" +
//            "\t AND lr.archived = 0\n" +
//            "\t AND lr.facility_id = ?1\n" +
//            "\t) dt\n" +
//            "\t  where\n" +
//            "\trowNum = 1),\n" +
//            "\tvaCauseOfDeath AS (\n" +
//            "\tSELECT\n" +
//            "\t hst.hiv_status,\n" +
//            "\t hst.person_id,\n" +
//            "\t hst.cause_of_death,\n" +
//            "\t hst.va_cause_of_death,\n" +
//            "\t hst.status_date\n" +
//            "\t  FROM\n" +
//            "\t (SELECT * FROM (SELECT DISTINCT (person_id) person_id, status_date, cause_of_death, va_cause_of_death,\n" +
//            "\thiv_status, ROW_NUMBER() OVER (PARTITION BY person_id ORDER BY status_date DESC)\n" +
//            "\t FROM hiv_status_tracker WHERE hiv_status ilike '%Died%' AND archived=0 AND status_date <= ?3 )s\n" +
//            "\tWHERE s.row_number=1) hst\n" +
//            "\tINNER JOIN hiv_enrollment_commencement he ON he.person_uuid = hst.person_id\n" +
//            "\t  WHERE hst.status_date <= ?3\n" +
//            "\t),\n" +
//            "\tcase_manager AS (\n" +
//            "\t SELECT DISTINCT ON (cmp.person_uuid)person_uuid AS caseperson, cmp.case_manager_id, CONCAT(cm.first_name, ' ', cm.last_name) AS caseManager FROM (SELECT person_uuid, case_manager_id,\n" +
//            "\t ROW_NUMBER () OVER (PARTITION BY person_uuid ORDER BY id DESC)\n" +
//            "\t FROM case_manager_patients) cmp  INNER JOIN case_manager cm ON cm.id=cmp.case_manager_id\n" +
//            "\t WHERE cmp.row_number=1 AND cm.facility_id=?1),\n" +
//            "\tclient_verification AS (\n" +
//            "\t SELECT * FROM (select person_uuid, data->'attempt'->0->>'outcome' AS clientVerificationOutCome,\n" +
//            "\tdata->'attempt'->0->>'verificationStatus' AS clientVerificationStatus,\n" +
//            "\tCAST (data->'attempt'->0->>'dateOfAttempt' AS DATE) AS dateOfOutcome,\n" +
//            "\tROW_NUMBER() OVER ( PARTITION BY person_uuid ORDER BY CAST(data->'attempt'->0->>'dateOfAttempt' AS DATE) DESC)\n" +
//            "\tfrom public.hiv_observation where type = 'Client Verification'\n" +
//            "\tAND archived = 0 AND CAST(data->'attempt'->0->>'dateOfAttempt' AS DATE) <= ?3 AND CAST(data->'attempt'->0->>'dateOfAttempt' AS DATE) >= ?2 AND facility_id = ?1\n" +
//            "\t) clientVerification WHERE row_number = 1 AND dateOfOutcome IS NOT NULL )\n" +
//            "\tSELECT DISTINCT ON (bd.personUuid) personUuid AS uniquePersonUuid,\n" +
//            "\tbd.*,\n" +
//            "\tCONCAT(bd.datimId, '_', bd.personUuid) AS ndrPatientIdentifier,\n" +
//            "\tp_lga.*,\n" +
//            "\tenroll.*,\n" +
//            "\tscd.*,\n" +
//            "\tcvlr.*,\n" +
//            "\tpdr.*,\n" +
//            "\tb.*,\n" +
//            "\tc.*,\n" +
//            "\te.*,\n" +
//            "\tca.dateOfCurrentRegimen,\n" +
//            "\tca.person_uuid70,\n" +
//            "\tCOALESCE(enroll.tpt_start_date, iptStart.dateOfIptStart) AS dateOfIptStart,\n" +
//            "\tCOALESCE(enroll.tpt_completion_date, CAST(iptN.tptCompletionDate AS DATE), ipt.iptCompletionDate) AS iptCompletionDate,\n" +
//            "\t(CASE WHEN COALESCE(iptN.tptCompletionStatus, ipt.iptCompletionStatus) = 'IPT Completed' THEN 'Treatment completed' ELSE COALESCE(iptN.tptCompletionStatus, ipt.iptCompletionStatus) END) AS iptCompletionStatus,\n" +
//            "\tCOALESCE(enroll.tpt_medication, iptStart.iptType) AS iptType, iptN.eligibilityTpt,\n" +
//            "\tcc.*,\n" +
//            "\tCOALESCE(c.date_devolved, dsd1.dateOfDevolvement) dateOfDevolvement, COALESCE(c.dsd_status, dsd1.modelDevolvedTo) modelDevolvedTo,  dsd2.dateOfCurrentDSD, COALESCE(c.dsd_model, dsd2.currentDSDModel) currentDSDModel, dsd2.dateReturnToSite, dsd2.currentDsdOutlet, dsd2.dsdOutlet,  \n" +
//            "\t(CASE WHEN COALESCE(tbTmentNew.tbTreatmentType, tbTment.tbTreatementType) IN ('New', 'Relapse', 'Relapsed') THEN 'New/Relapse' ELSE COALESCE(tbTmentNew.tbTreatmentType, tbTment.tbTreatementType) END)  AS tbTreatementType, tbTmentNew.cadScore,\n" +
//            "\tCOALESCE(tbTmentNew.tbTreatmentStartDate, tbTment.tbTreatmentStartDate) AS tbTreatmentStartDate,\n" +
//            "\tCOALESCE(tbTmentNew.treatmentOutcome, tbTment.tbTreatmentOutcome) AS tbTreatmentOutcome,\n" +
//            "\tCOALESCE(tbTmentNew.completionDate, tbTment.tbCompletionDate) AS tbCompletionDate,\n" +
//            "\tCOALESCE(tbTmentNew.person_uuid_tb, tbTment.tbTreatmentPersonUuid) AS tbTreatmentPersonUuid,\n" +
//            "\t(CASE WHEN (tbTmentNew.clinicallyEvaulated = 'Yes' AND tbTmentNew.tbScreeningType ILIKE '%Chest X-Ray with CAD and/or Symptom screening%' AND tbTmentNew.chestXrayDone = 'Yes' AND negativeTb.tbDiagnosticResult IS NOT NULL AND tbTmentNew.cadScore >= 40) THEN CAST(tbTmentNew.dateOfChestXrayResultTestDone AS DATE) ELSE NULL END)  AS dateTbScoreCad, (CASE WHEN (tbTmentNew.clinicallyEvaulated = 'Yes' AND tbTmentNew.tbScreeningType ILIKE '%Chest X-Ray with CAD and/or Symptom screening%' AND tbTmentNew.chestXrayDone = 'Yes' AND tbTmentNew.cadScore >= 40 AND negativeTb.tbDiagnosticResult IS NOT NULL) THEN tbTmentNew.chestXrayResultTest ELSE NULL END) AS resultTbScoreCad,\n" +
//            "\ttbSample.*,\n" +
//            "\ttbResult.*,\n" +
//            "\ttbS.*,\n" +
//            "\ttbl.*,\n" +
//            "\tcrypt.*,\n" +
//            "\tCOALESCE (vaod.cause_of_death, ct.cause_of_death) AS causeOfDeath,\n" +
//            "\tCOALESCE (vaod.va_cause_of_death, ct.va_cause_of_death) AS vaCauseOfDeath,\n" +
//            "\t(CASE WHEN prepre.status ILIKE '%DEATH%' THEN 'Died'\n" +
//            "\tWHEN prepre.status ILIKE '%out%' THEN 'Transferred Out'\n" +
//            "\tWHEN pre.status ILIKE '%DEATH%' THEN 'Died'\n" +
//            "\tWHEN pre.status ILIKE '%out%' THEN 'Transferred Out'\n" +
//            "\tWHEN (prepre.status ILIKE '%IIT%' OR prepre.status ILIKE '%stop%') AND (pre.status ILIKE '%ACTIVE%') THEN 'Active Restart'\n" +
//            "\tWHEN prepre.status ILIKE '%ACTIVE%' AND pre.status ILIKE '%ACTIVE%' THEN 'Active' ELSE REPLACE(pre.status, '_', ' ') END ) AS previousStatus,\n" +
//            "\tCAST((CASE WHEN prepre.status ILIKE '%DEATH%' THEN prepre.status_date\n" +
//            "\tWHEN prepre.status ILIKE '%out%' THEN prepre.status_date\n" +
//            "\tWHEN pre.status ILIKE '%DEATH%' THEN pre.status_date\n" +
//            "\tWHEN pre.status ILIKE '%out%' THEN pre.status_date\n" +
//            "\tWHEN (prepre.status ILIKE '%IIT%' OR prepre.status ILIKE '%stop%' ) AND (pre.status ILIKE '%ACTIVE%') THEN pre.status_date WHEN prepre.status ILIKE '%ACTIVE%' AND pre.status ILIKE '%ACTIVE%' THEN pre.status_date ELSE pre.status_date\n" +
//            "\tEND ) AS DATE)AS previousStatusDate,\n" +
//            "\t(CASE WHEN ((pre.status ILIKE '%IIT%' OR pre.status ILIKE '%stop%') AND (ct.status ILIKE '%ACTIVE%')) THEN 'Active Restart'\n" +
//            "\tWHEN ct.status ILIKE '%ACTIVE%' THEN 'Active'\n" +
//            "\tWHEN ct.status ILIKE '%ART Transfer In%' THEN ''\n" +
//            "\tWHEN prepre.status ILIKE '%DEATH%' THEN 'Died'\n" +
//            "\tWHEN prepre.status ILIKE '%out%' THEN 'Transferred Out'\n" +
//            "\tWHEN pre.status ILIKE '%DEATH%' THEN 'Died'\n" +
//            "\tWHEN pre.status ILIKE '%out%' THEN 'Transferred Out'\n" +
//            "\tWHEN ct.status ILIKE '%IIT%' THEN 'IIT'\n" +
//            "\tWHEN ct.status ILIKE '%out%' THEN 'Transferred Out'\n" +
//            "\tWHEN ct.status ILIKE '%DEATH%' THEN 'Died'\n" +
//            "\tWHEN pre.status ILIKE '%ACTIVE%' AND ct.status ILIKE '%ACTIVE%' THEN 'Active'\n" +
//            "\tELSE REPLACE(ct.status, '_', ' ') END ) AS currentStatus,\n" +
//            "\tCAST((CASE WHEN ct.status ILIKE '%ACTIVE%' THEN ct.status_date\n" +
//            "\tWHEN ct.status ILIKE '%ART Transfer In%' THEN ct.status_date\n" +
//            "\tWHEN prepre.status ILIKE '%DEATH%' THEN prepre.status_date\n" +
//            "\tWHEN prepre.status ILIKE '%out%' THEN prepre.status_date\n" +
//            "\tWHEN pre.status ILIKE '%DEATH%' THEN pre.status_date\n" +
//            "\tWHEN pre.status ILIKE '%out%' THEN pre.status_date\n" +
//            "\tWHEN ct.status ILIKE '%IIT%' THEN\n" +
//            "\tCASE WHEN (pre.status ILIKE '%DEATH%' OR pre.status ILIKE '%out%' OR pre.status ILIKE '%stop%') THEN pre.status_date ELSE ct.status_date END\n" +
//            "\tWHEN ct.status ILIKE '%stop%' THEN\n" +
//            "\tCASE\n" +
//            "\tWHEN (pre.status ILIKE '%DEATH%' OR pre.status ILIKE '%out%' OR pre.status ILIKE '%IIT%') THEN ct.status_date ELSE pre.status_date END\n" +
//            "\tWHEN ct.status ILIKE '%out%' THEN\n" +
//            "\tCASE WHEN (pre.status ILIKE '%DEATH%' OR pre.status ILIKE '%stop%' OR pre.status ILIKE '%IIT%') THEN pre.status_date\n" +
//            "\tELSE ct.status_date END\n" +
//            "\tWHEN (pre.status ILIKE '%IIT%' OR pre.status ILIKE '%stop%') AND (ct.status ILIKE '%ACTIVE%') THEN ct.status_date\n" +
//            "\tWHEN pre.status ILIKE '%ACTIVE%' AND ct.status ILIKE '%ACTIVE%' THEN ct.status_date ELSE ct.status_date END )AS DATE) AS currentStatusDate,\n" +
//            "\tcvl.clientVerificationStatus, cvl.clientVerificationOutCome,\n" +
//            "\t(CASE WHEN prepre.status ILIKE '%DEATH%' THEN FALSE\n" +
//            "\tWHEN prepre.status ILIKE '%out%' THEN FALSE\n" +
//            "\tWHEN pre.status ILIKE '%DEATH%' THEN FALSE\n" +
//            "\tWHEN pre.status ILIKE '%out%' THEN FALSE\n" +
//            "\tWHEN ct.status ILIKE '%IIT%' THEN FALSE\n" +
//            "\tWHEN ct.status ILIKE '%out%' THEN FALSE\n" +
//            "\tWHEN ct.status ILIKE '%DEATH%' THEN FALSE\n" +
//            "\tWHEN ct.status ILIKE '%stop%' THEN FALSE\n" +
//            "\tWHEN (nvd.age >= 15 AND nvd.regimen ILIKE '%DTG%'\n" +
//            "\tAND enroll.artstartdate + 91 < ?3 AND ct.status ILIKE '%ACTIVE%' AND prepre.status ILIKE '%ACTIVE%' AND prepre.status ILIKE '%ACTIVE%') THEN TRUE\n" +
//            "\tWHEN (nvd.age >= 15 AND nvd.regimen NOT ILIKE '%DTG%'\n" +
//            "\tAND enroll.artstartdate + 181 < ?3 AND ct.status ILIKE '%ACTIVE%' AND prepre.status ILIKE '%ACTIVE%' AND prepre.status ILIKE '%ACTIVE%') THEN TRUE\n" +
//            "\tWHEN (nvd.age <= 15 AND enroll.artstartdate + 181 < ?3 AND ct.status ILIKE '%ACTIVE%' AND prepre.status ILIKE '%ACTIVE%' AND prepre.status ILIKE '%ACTIVE%') THEN TRUE\n" +
//            "\tWHEN CAST(NULLIF(REGEXP_REPLACE(cvlr.currentviralload, '[^0-9]', '', 'g'), '') AS INTEGER) IS NULL\n" +
//            "\tAND scd.dateofviralloadsamplecollection IS NULL AND\n" +
//            "\tcvlr.dateofcurrentviralload IS NULL\n" +
//            "\tAND CAST(enroll.artstartdate AS DATE) + 181 < ?3 AND ct.status ILIKE '%ACTIVE%' AND prepre.status ILIKE '%ACTIVE%' AND prepre.status ILIKE '%ACTIVE%' THEN TRUE\n" +
//            "\tWHEN CAST(NULLIF(REGEXP_REPLACE(cvlr.currentviralload, '[^0-9]', '', 'g'), '') AS INTEGER) IS NULL\n" +
//            "\tAND scd.dateofviralloadsamplecollection IS NOT NULL AND\n" +
//            "\tcvlr.dateofcurrentviralload IS NULL\n" +
//            "\tAND CAST(enroll.artstartdate AS DATE) + 91 < ?3 AND ct.status ILIKE '%ACTIVE%' AND prepre.status ILIKE '%ACTIVE%' AND prepre.status ILIKE '%ACTIVE%' THEN TRUE\n" +
//            "\tWHEN CAST(NULLIF(REGEXP_REPLACE(cvlr.currentviralload, '[^0-9]', '', 'g'), '') AS INTEGER) < 1000\n" +
//            "\tAND( scd.dateofviralloadsamplecollection < cvlr.dateofcurrentviralload\n" +
//            "\tOR  scd.dateofviralloadsamplecollection IS NULL )\n" +
//            "\tAND CAST(cvlr.dateofcurrentviralload AS DATE) + 181 < ?3 AND ct.status ILIKE '%ACTIVE%' AND prepre.status ILIKE '%ACTIVE%' AND prepre.status ILIKE '%ACTIVE%' THEN TRUE\n" +
//            "\tWHEN  CAST(NULLIF(REGEXP_REPLACE(cvlr.currentviralload, '[^0-9]', '', 'g'), '') AS INTEGER) < 1000\n" +
//            "\tAND (scd.dateofviralloadsamplecollection > cvlr.dateofcurrentviralload\n" +
//            "\tOR cvlr.dateofcurrentviralload IS NULL )\n" +
//            "\tAND CAST(scd.dateofviralloadsamplecollection AS DATE) + 91 < ?3 AND ct.status ILIKE '%ACTIVE%' AND prepre.status ILIKE '%ACTIVE%' AND prepre.status ILIKE '%ACTIVE%' THEN TRUE\n" +
//            "\tWHEN CAST(NULLIF(REGEXP_REPLACE(cvlr.currentviralload, '[^0-9]', '', 'g'), '') AS INTEGER) > 1000\n" +
//            "\tAND ( scd.dateofviralloadsamplecollection < cvlr.dateofcurrentviralload OR scd.dateofviralloadsamplecollection IS NULL)\n" +
//            "\tAND CAST(cvlr.dateofcurrentviralload AS DATE) + 91 < ?3 AND ct.status ILIKE '%ACTIVE%' AND prepre.status ILIKE '%ACTIVE%' AND prepre.status ILIKE '%ACTIVE%' THEN TRUE\n" +
//            "\tWHEN CAST(NULLIF(REGEXP_REPLACE(cvlr.currentviralload, '[^0-9]', '', 'g'), '') AS INTEGER) > 1000 AND (scd.dateofviralloadsamplecollection > cvlr.dateofcurrentviralload OR cvlr.dateofcurrentviralload IS NULL)\n" +
//            "\tAND CAST(scd.dateofviralloadsamplecollection AS DATE) + 91 < ?3 AND ct.status ILIKE '%ACTIVE%' AND prepre.status ILIKE '%ACTIVE%' AND prepre.status ILIKE '%ACTIVE%' THEN TRUE\n" +
//            "\tELSE FALSE END ) AS vlEligibilityStatus,\n" +
//            "\tCAST(NULLIF(REGEXP_REPLACE(cvlr.currentviralload, '[^0-9]', '', 'g'), '') AS INTEGER) AS test,\n" +
//            "\t(CASE WHEN prepre.status ILIKE '%DEATH%' THEN NULL\n" +
//            "\tWHEN prepre.status ILIKE '%out%' THEN NULL\n" +
//            "\tWHEN pre.status ILIKE '%DEATH%' THEN NULL\n" +
//            "\tWHEN pre.status ILIKE '%out%' THEN NULL\n" +
//            "\tWHEN ct.status ILIKE '%IIT%' THEN NULL\n" +
//            "\tWHEN ct.status ILIKE '%out%' THEN NULL\n" +
//            "\tWHEN ct.status ILIKE '%DEATH%' THEN NULL\n" +
//            "\tWHEN ct.status ILIKE '%stop%' THEN NULL\n" +
//            "\tWHEN (nvd.age >= 15\n" +
//            "\tAND nvd.regimen ILIKE '%DTG%'\n" +
//            "\tAND enroll.artstartdate + 91 < ?3 AND ct.status ILIKE '%ACTIVE%' AND prepre.status ILIKE '%ACTIVE%' AND prepre.status ILIKE '%ACTIVE%')\n" +
//            "\tTHEN CAST(enroll.artstartdate + 91 AS DATE)\n" +
//            "\tWHEN (nvd.age >= 15\n" +
//            "\tAND nvd.regimen NOT ILIKE '%DTG%'\n" +
//            "\tAND enroll.artstartdate + 181 < ?3 AND ct.status ILIKE '%ACTIVE%' AND prepre.status ILIKE '%ACTIVE%' AND prepre.status ILIKE '%ACTIVE%')\n" +
//            "\tTHEN CAST(enroll.artstartdate + 181 AS DATE)\n" +
//            "\tWHEN (nvd.age <= 15 AND enroll.artstartdate + 181 < ?3 AND ct.status ILIKE '%ACTIVE%' AND prepre.status ILIKE '%ACTIVE%' AND prepre.status ILIKE '%ACTIVE%')\n" +
//            "\tTHEN CAST(enroll.artstartdate + 181 AS DATE)\n" +
//            "\tWHEN CAST(NULLIF(REGEXP_REPLACE(cvlr.currentviralload, '[^0-9]', '', 'g'), '') AS INTEGER) IS NULL\n" +
//            "\tAND scd.dateofviralloadsamplecollection IS NULL AND\n" +
//            "\tcvlr.dateofcurrentviralload IS NULL\n" +
//            "\tAND CAST(enroll.artstartdate AS DATE) + 181 < ?3 AND ct.status ILIKE '%ACTIVE%' AND prepre.status ILIKE '%ACTIVE%' AND prepre.status ILIKE '%ACTIVE%' THEN\n" +
//            "\tCAST(enroll.artstartdate AS DATE) + 181\n" +
//            "\tWHEN CAST(NULLIF(REGEXP_REPLACE(cvlr.currentviralload, '[^0-9]', '', 'g'), '') AS INTEGER) IS NULL\n" +
//            "\tAND scd.dateofviralloadsamplecollection IS NOT NULL AND\n" +
//            "\tcvlr.dateofcurrentviralload IS NULL\n" +
//            "\tAND CAST(enroll.artstartdate AS DATE) + 91 < ?3 AND ct.status ILIKE '%ACTIVE%' AND prepre.status ILIKE '%ACTIVE%' AND prepre.status ILIKE '%ACTIVE%' THEN\n" +
//            "\tCAST(enroll.artstartdate AS DATE) + 91\n" +
//            "\tWHEN CAST(NULLIF(REGEXP_REPLACE(cvlr.currentviralload, '[^0-9]', '', 'g'), '') AS INTEGER) < 1000\n" +
//            "\tAND( scd.dateofviralloadsamplecollection < cvlr.dateofcurrentviralload\n" +
//            "\tOR  scd.dateofviralloadsamplecollection IS NULL )\n" +
//            "\tAND CAST(cvlr.dateofcurrentviralload AS DATE) + 181 < ?3 AND ct.status ILIKE '%ACTIVE%' AND prepre.status ILIKE '%ACTIVE%' AND prepre.status ILIKE '%ACTIVE%'\n" +
//            "\tTHEN CAST(cvlr.dateofcurrentviralload AS DATE) + 181\n" +
//            "\tWHEN  CAST(NULLIF(REGEXP_REPLACE(cvlr.currentviralload, '[^0-9]', '', 'g'), '') AS INTEGER) < 1000\n" +
//            "\tAND (scd.dateofviralloadsamplecollection > cvlr.dateofcurrentviralload\n" +
//            "\tOR cvlr.dateofcurrentviralload IS NULL)\n" +
//            "\tAND CAST(scd.dateofviralloadsamplecollection AS DATE) + 91 < ?3 AND ct.status ILIKE '%ACTIVE%' AND prepre.status ILIKE '%ACTIVE%' AND prepre.status ILIKE '%ACTIVE%' THEN\n" +
//            "\tCAST(scd.dateofviralloadsamplecollection AS DATE) + 91\n" +
//            "\tWHEN CAST(NULLIF(REGEXP_REPLACE(cvlr.currentviralload, '[^0-9]', '', 'g'), '') AS INTEGER) > 1000\n" +
//            "\tAND ( scd.dateofviralloadsamplecollection < cvlr.dateofcurrentviralload OR scd.dateofviralloadsamplecollection IS NULL)\n" +
//            "\tAND CAST(cvlr.dateofcurrentviralload AS DATE) + 91 < ?3 AND ct.status ILIKE '%ACTIVE%' AND prepre.status ILIKE '%ACTIVE%' AND prepre.status ILIKE '%ACTIVE%' THEN\n" +
//            "\tCAST(cvlr.dateofcurrentviralload AS DATE) + 91\n" +
//            "\tWHEN CAST(NULLIF(REGEXP_REPLACE(cvlr.currentviralload, '[^0-9]', '', 'g'), '') AS INTEGER) > 1000 AND (scd.dateofviralloadsamplecollection > cvlr.dateofcurrentviralload OR cvlr.dateofcurrentviralload IS NULL)\n" +
//            "\tAND CAST(scd.dateofviralloadsamplecollection AS DATE) + 91 < ?3 AND ct.status ILIKE '%ACTIVE%' AND prepre.status ILIKE '%ACTIVE%' AND prepre.status ILIKE '%ACTIVE%' THEN\n" +
//            "\tCAST(scd.dateofviralloadsamplecollection AS DATE) + 91 ELSE NULL END) AS dateOfVlEligibilityStatus,\n" +
//            "\t(CASE WHEN cd.cd4lb IS NOT NULL THEN  cd.cd4lb\n" +
//            "\tWHEN  enroll.cd_4 IS NOT NULL THEN CAST(enroll.cd_4 as VARCHAR)\n" +
//            "\tELSE NULL END) as lastCd4Count,\n" +
//            "\t(CASE WHEN cd.dateOfCd4Lb IS NOT NULL AND cd.cd4lb IS NOT NULL THEN  CAST(cd.dateOfCd4Lb as DATE)\n" +
//            "\tWHEN enroll.artStartDate IS NOT NULL AND enroll.cd_4 IS NOT NULL THEN CAST(enroll.artStartDate as DATE)\n" +
//            "\tELSE NULL END) as dateOfLastCd4Count,\n" +
//            "\tINITCAP(cm.caseManager) AS caseManager,\n" +
//            "\t-- Peter Start\n" +
//            "\ttbTmentNew.specimenSentDate,\n" +
//            "\tCASE WHEN posTb.personTbResult IS NOT NULL THEN TRUE ELSE FALSE END AS hasActiveTb,\n" +
//            "\tCASE WHEN posTb.personTbResult IS NOT NULL THEN posTb.dateofTbDiagnosticResultReceived ELSE posTb.dateofTbDiagnosticResultReceived END AS dateOfTbPositiveResult,\n" +
//            "\ttbTmentNew.tbTreatmentStartDate AS tbTreatmentStartDateRaw,\n" +
//            "\tiptN.tptCompletionStatus AS tptCompletionStatusRaw,\n" +
//            "\tCAST(iptN.tptCompletionDate AS DATE) AS tptCompletionDateRaw,\n" +
//            "\tpharmIpt.pharm_tpt_initiation_date AS pharmacyTptStartDateRaw,\n" +
//            "\tpharmIpt.pharm_tpt_any_refill_date AS pharmacyTptEverReceivedDateRaw,\n" +
//            "\t-- Expose multi-drug variables\n" +
//            "\tpharmIpt.pharm_6h_start_date,\n" +
//            "\tpharmIpt.pharm_6h_any_date,\n" +
//            "\tpharmIpt.pharm_3hp_start_date,\n" +
//            "\tpharmIpt.pharm_3hp_any_date,\n" +
//            "\tpharmIpt.pharm_3rh_start_date,\n" +
//            "\tpharmIpt.pharm_3rh_any_date\n" +
//            "\t-- Peter End\n" +
//            "\tFROM bio_data bd\n" +
//            "\tINNER JOIN hivEnrollment enroll ON enroll.personUuid101 = bd.personUuid\n" +
//            "\t LEFT JOIN patient_lga p_lga on p_lga.personUuid11 = bd.personUuid\n" +
//            "\t LEFT JOIN pharmacy_details_regimen pdr ON pdr.person_uuid40 = bd.personUuid\n" +
//            "\t LEFT JOIN current_clinical c ON c.person_uuid10 = bd.personUuid\n" +
//            "\t LEFT JOIN sample_collection_date scd ON scd.person_uuid120 = bd.personUuid\n" +
//            "\t LEFT JOIN current_vl_result  cvlr ON cvlr.person_uuid130 = bd.personUuid\n" +
//            "\t LEFT JOIN  labCD4 cd on cd.cd4_person_uuid = bd.personUuid\n" +
//            "\t LEFT JOIN eac e ON e.person_uuid50 = bd.personUuid\n" +
//            "\t LEFT JOIN biometric b ON b.person_uuid60 = bd.personUuid\n" +
//            "\t LEFT JOIN current_regimen  ca ON ca.person_uuid70 = bd.personUuid\n" +
//            "\t LEFT JOIN ipt ipt ON ipt.personUuid80 = bd.personUuid\n" +
//            "\t LEFT JOIN iptNew iptN ON iptN.person_uuid = bd.personUuid\n" +
//            "\t LEFT JOIN cervical_cancer cc ON cc.person_uuid90 = bd.personUuid\n" +
//            "\t LEFT JOIN current_status ct ON ct.cuPersonUuid = bd.personUuid\n" +
//            "\t LEFT JOIN previous pre ON pre.prePersonUuid = ct.cuPersonUuid\n" +
//            "\t LEFT JOIN previous_previous prepre ON prepre.prePrePersonUuid = ct.cuPersonUuid\n" +
//            "\t LEFT JOIN naive_vl_data nvd ON nvd.nvl_person_uuid = bd.personUuid\n" +
//            "\t LEFT JOIN tb_sample_collection tbSample ON tbSample.personTbSample = bd.personUuid\n" +
//            "\t LEFT JOIN  tbTreatment tbTment ON tbTment.tbTreatmentPersonUuid = bd.personUuid\n" +
//            "\t LEFT JOIN  tbTreatmentNew tbTmentNew ON tbTmentNew.person_uuid_tb = bd.personUuid\n" +
//            "\t LEFT JOIN  current_tb_result tbResult ON tbResult.personTbResult = bd.personUuid\n" +
//            "\t LEFT JOIN crytococal_antigen crypt on crypt.personuuid12= bd.personUuid\n" +
//            "\t LEFT JOIN  tbstatus tbS on tbS.person_uuid = bd.personUuid\n" +
//            "\t LEFT JOIN  tblam tbl  on tbl.personuuidtblam = bd.personUuid\n" +
//            "\t LEFT JOIN  dsd1 dsd1  on dsd1.person_uuid_dsd_1 = bd.personUuid\n" +
//            "\t LEFT JOIN  dsd2 dsd2  on dsd2.person_uuid_dsd_2 = bd.personUuid\n" +
//            "\t LEFT JOIN case_manager cm on cm.caseperson= bd.personUuid\n" +
//            "\t LEFT JOIN client_verification cvl on cvl.person_uuid = bd.personUuid\n" +
//            "\t LEFT JOIN vaCauseOfDeath vaod ON vaod.person_id = bd.personUuid\n" +
//            "\t LEFT JOIN negativeTbDiagnosticResults negativeTb ON negativeTb.personTbResult = bd.personUuid AND negativeTb.dateOfTbSampleCollected = tbTmentNew.specimenSentDate\n" +
//            "\t LEFT JOIN ipt_s iptStart ON iptStart.person_uuid = bd.personUuid\n" +
//            "\t -- Peter Start\n" +
//            "\t LEFT JOIN positiveTbDiagnosticResults posTb ON posTb.personTbResult = bd.personUuid\n" +
//            "\t LEFT JOIN pharmacy_tpt_data pharmIpt ON pharmIpt.pharm_person_uuid = bd.personUuid",")", ARTSummaryQuery.SUMMARY_ART_QUERY);
//}
