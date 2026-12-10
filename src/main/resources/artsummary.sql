WITH all_records AS (
    WITH bio_data AS (SELECT DISTINCT (p.uuid) AS personUuid,p.hospital_number AS hospitalNumber,
                                      EXTRACT(YEAR FROM  AGE(:endDate, date_of_birth)) AS age,
                                      INITCAP(p.sex) AS gender,
                                      p.date_of_birth AS dateOfBirth,
                                      facility.name AS facilityName,
                                      facility_lga.name AS lga,
                                      facility_state.name AS state,
                                      boui.code AS datimId,
                                      p.date_of_registration as dateOfRegistration,
                                      CAST(EXTRACT(YEAR FROM AGE(date_of_birth)) AS int) AS age_years,
                                      CASE
                                          WHEN date_of_birth IS NULL THEN 'Unknown'
                                          WHEN EXTRACT(YEAR FROM AGE(date_of_birth)) < 1 THEN '<1'
                                          WHEN EXTRACT(YEAR FROM AGE(date_of_birth)) BETWEEN 1 AND 4 THEN '1-4'
                                          WHEN EXTRACT(YEAR FROM AGE(date_of_birth)) BETWEEN 5 AND 9 THEN '5-9'
                                          WHEN EXTRACT(YEAR FROM AGE(date_of_birth)) BETWEEN 10 AND 14 THEN '10-14'
                                          WHEN EXTRACT(YEAR FROM AGE(date_of_birth)) BETWEEN 15 AND 19 THEN '15-19'
                                          WHEN EXTRACT(YEAR FROM AGE(date_of_birth)) BETWEEN 20 AND 24 THEN '20-24'
                                          WHEN EXTRACT(YEAR FROM AGE(date_of_birth)) BETWEEN 25 AND 29 THEN '25-29'
                                          WHEN EXTRACT(YEAR FROM AGE(date_of_birth)) BETWEEN 30 AND 34 THEN '30-34'
                                          WHEN EXTRACT(YEAR FROM AGE(date_of_birth)) BETWEEN 35 AND 39 THEN '35-39'
                                          WHEN EXTRACT(YEAR FROM AGE(date_of_birth)) BETWEEN 40 AND 44 THEN '40-44'
                                          WHEN EXTRACT(YEAR FROM AGE(date_of_birth)) BETWEEN 45 AND 49 THEN '45-49'
                                          ELSE '50+'
                                          END AS age_group
                      FROM patient_person p
                               INNER JOIN base_organisation_unit facility ON facility.id = facility_id
                               INNER JOIN base_organisation_unit facility_lga ON facility_lga.id = facility.parent_organisation_unit_id
                               INNER JOIN base_organisation_unit facility_state ON facility_state.id = facility_lga.parent_organisation_unit_id
                               INNER JOIN base_organisation_unit_identifier boui ON boui.organisation_unit_id = facility_id AND boui.name='DATIM_ID'
                               INNER JOIN hiv_enrollment_commencement h ON h.person_uuid = p.uuid
                      WHERE p.facility_id = :facilityId AND p.archived = 0
    ),
         hivEnrollment AS (
             SELECT person_uuid personUuid101, unique_id uniqueId, date_art_started artStartDate, dateEnrolled, hrt.description regimenLineAtStart, is_kp, kp_typology_id,
                    hr.description regimenAtStart, ecareEntry.display careEntry, eSetting.display enrollmentSetting, ovc_unique_id ovcNumber, household_unique_number householdNumber,
                    hrInh.description tpt_medication, tpt_dose, tpt_start_date, tpt_completed, tpt_completion_date, cd_4 FROM (
                                                                                                                                  SELECT person_uuid, unique_id, is_kp, kp_typology_id, COALESCE(date_art_started,visit_date,date_enrolled_in_hiv_care) date_art_started, COALESCE(date_enrolled_in_hiv_care, visit_date) dateEnrolled,
                                                                                                                                         visit_date, regimen_line_id, regimen_id, care_entry_point_id, enrollment_setting, ovc_data->>'ovc_unique_id' ovc_unique_id, ovc_data->>'household_unique_number' household_unique_number,
                                                                                                                                      tpt_medication, tpt_dose, tpt_start_date, tpt_completed, tpt_completion_date,COALESCE(cd4_at_art_start, cd4_percentage) AS cd_4,
                                                                                                                                      ROW_NUMBER() OVER (PARTITION BY person_uuid ORDER by visit_date DESC) rnkk
                                                                                                                                  FROM hiv_enrollment_commencement
                                                                                                                                  WHERE archived = 0 AND visit_date BETWEEN '1901-01-01' AND :endDate AND facility_id = :facilityId AND CAST(regimen_line_id AS INTEGER) IN (1,2,3,4,14, 16)
                                                                                                                              ) sub
                                                                                                                                  LEFT JOIN base_application_codeset eSetting ON eSetting.code = sub.enrollment_setting
                                                                                                                                  LEFT JOIN base_application_codeset ecareEntry ON ecareEntry.code = sub.care_entry_point_id
                                                                                                                                  LEFT JOIN hiv_regimen hrInh ON hrInh.id = sub.tpt_medication
                                                                                                                                  INNER JOIN hiv_regimen hr ON hr.id = sub.regimen_id
                                                                                                                                  INNER JOIN hiv_regimen_type hrt ON hrt.id = sub.regimen_line_id AND sub.regimen_line_id IN (1,2,3,4,14, 16)
             WHERE rnkk = 1
         ),
         patient_lga as (select DISTINCT ON (personUuid) personUuid as personUuid11,
    case when (addr ~ '^[0-9\\\\.]+$') =TRUE
    then (select name from base_organisation_unit where id = cast(addr as int)) ELSE
    (select name from base_organisation_unit where id = cast(facilityLga as int)) end as lgaOfResidence
	from (
	 select pp.uuid AS personUuid, facility_lga.parent_organisation_unit_id AS facilityLga, (jsonb_array_elements(pp.address->'address')->>'district') as addr from patient_person pp
	LEFT JOIN base_organisation_unit facility_lga ON facility_lga.id = CAST (pp.organization->'id' AS INTEGER)
	) dt),
	current_clinical AS (SELECT * FROM (
	SELECT tvs.person_uuid AS person_uuid10, hac.visit_date, CAST(tvs.capture_date AS DATE),
	CASE
	WHEN hac.tb_screen IS NOT NULL THEN hac.visit_date
	ELSE NULL
	END AS dateOfTbScreened1, who_staging_id, cd4_data, cryptococcal_screening_status,
	(CASE
	WHEN INITCAP(pp.sex) = 'Male' THEN NULL
	WHEN hac.pregnancy_status IS NOT NULL THEN preg.display
	END ) AS pregnancyStatus, bac.display AS currentClinicalStage,
	body_weight AS currentWeight, tbs.display AS tbStatus1, bacDsdStatus.display dsd_status, bacDsdModel.display dsd_model, date_devolved,
	ROW_NUMBER() OVER (PARTITION BY hac.person_uuid ORDER BY hac.visit_date DESC) AS rnkkkk
	FROM hiv_art_clinical hac
	INNER JOIN triage_vital_sign tvs ON tvs.uuid = hac.vital_sign_uuid
	LEFT JOIN patient_person pp ON hac.person_uuid = pp.uuid
	INNER JOIN hiv_enrollment_commencement he ON he.person_uuid = hac.person_uuid
	LEFT JOIN base_application_codeset bacDsdStatus ON bacDsdStatus.code = hac.dsd_status
	LEFT JOIN base_application_codeset bacDsdModel ON bacDsdModel.code = hac.dsd_model
	LEFT JOIN base_application_codeset bac ON bac.id = hac.clinical_stage_id
	LEFT JOIN base_application_codeset preg ON preg.code = hac.pregnancy_status
	LEFT JOIN base_application_codeset tbs ON tbs.id = CASE WHEN hac.tb_status ~ '^[0-9]+$' THEN CAST(hac.tb_status AS INTEGER) ELSE 0 END
	WHERE hac.archived = 0 AND he.archived = 0 AND tvs.archived = 0 AND he.facility_id = :facilityId  AND hac.visit_date BETWEEN '1901-01-01' AND :endDate) subQ where rnkkkk = 1
	),
	sample_collection_date AS (
	  SELECT sample.date_sample_collected as dateOfViralLoadSampleCollection, patient_uuid as person_uuid120  FROM (
	SELECT lt.viral_load_indication, sm.facility_id,CAST(sm.date_sample_collected AS DATE), sm.patient_uuid, sm.archived, ROW_NUMBER () OVER (PARTITION BY sm.patient_uuid ORDER BY date_sample_collected DESC) as rnkk
	FROM public.laboratory_sample  sm
	  INNER JOIN public.laboratory_test lt ON lt.id = sm.test_id
	WHERE lt.lab_test_id=16 AND CAST(sm.date_sample_collected AS DATE) <= :endDate AND (sm.archived is null OR sm.archived = 0)
	AND  lt.viral_load_indication !=719
	AND sm.date_sample_collected IS NOT null
	 )as sample
	WHERE sample.rnkk = 1 AND sample.facility_id = :facilityId),
	tbstatus as (
	WITH cs AS (
	WITH FilteredObservations AS (
	 SELECT id, person_uuid, date_of_observation AS dateOfTbScreened,
	(CASE
	WHEN data->'tbIptScreening'->>'status' = 'Presumptive TB and referred for evaluation'
	THEN 'Presumptive TB'
	ELSE data->'tbIptScreening'->>'status'
	 END) AS tbStatus,
	CASE
	WHEN EXTRACT(MONTH FROM CAST (date_of_observation AS DATE)) BETWEEN 10 AND 12
	OR EXTRACT(MONTH FROM CAST (date_of_observation AS DATE)) BETWEEN 1 AND 3
	THEN 'October - March'
	WHEN EXTRACT(MONTH FROM CAST (date_of_observation AS DATE)) BETWEEN 4 AND 9
	THEN 'April - September'
	 END AS reportingPeriod,
	EXTRACT(YEAR FROM date_of_observation) AS yearOfReporting,
	 data->'tbIptScreening'->>'tbScreeningType' AS tbScreeningType,
	 ROW_NUMBER() OVER (PARTITION BY person_uuid ORDER BY date_of_observation DESC) AS rowNums
	 FROM
	 hiv_observation
	 WHERE
	 type = 'Chronic Care'
	 AND data IS NOT NULL AND archived = 0
	 -- Peter Start
	-- AND date_of_observation BETWEEN (CAST (:endDate AS DATE) - INTERVAL '6 MONTHS') AND CAST(:endDate AS DATE)
	-- Peter End
	),
	FilteredLatestObservations AS (
	 SELECT id, person_uuid, dateOfTbScreened, tbStatus, tbScreeningType, reportingPeriod, yearOfReporting
	 FROM
	 FilteredObservations
	 WHERE rowNums = 1
	),
	ReportingPeriod AS (
	 SELECT
	 CASE
	WHEN EXTRACT(MONTH FROM CAST (:endDate AS DATE)) BETWEEN 10 AND 12
	OR EXTRACT(MONTH FROM CAST (:endDate AS DATE)) BETWEEN 1 AND 3
	THEN 'October - March'
	WHEN EXTRACT(MONTH FROM CAST (:endDate AS DATE)) BETWEEN 4 AND 9
	THEN 'April - September'
	 END AS currentReportingPeriod
	),
	PresumptiveCheck AS (
	SELECT DISTINCT person_uuid, ho.date_of_observation dateScreened, ho.data->'tbIptScreening'->>'status' AS tbStatus, ho.data->'tbIptScreening'->>'tbScreeningType' tbScreeningType,
	CASE
	WHEN EXTRACT(MONTH FROM CAST (ho.date_of_observation AS DATE)) BETWEEN 10 AND 12
	OR EXTRACT(MONTH FROM CAST (ho.date_of_observation AS DATE)) BETWEEN 1 AND 3
	THEN 'October - March'
	WHEN EXTRACT(MONTH FROM CAST (ho.date_of_observation AS DATE)) BETWEEN 4 AND 9
	THEN 'April - September'
	 END AS preSumpReportingPeriod
	FROM hiv_observation ho
	  WHERE ho.type = 'Chronic Care'
	AND ho.data IS NOT NULL
	-- Peter Start
	-- AND ho.archived = 0 AND ho.date_of_observation BETWEEN (CAST (:endDate AS DATE) - INTERVAL '6 MONTHS') AND CAST(:endDate AS DATE)
	-- Peter End
	AND ho.data->'tbIptScreening'->>'status' ILIKE 'Presumptive TB%'
	)
	SELECT
	lo.id,
	lo.person_uuid,
	CASE WHEN rp.currentReportingPeriod = pc.preSumpReportingPeriod THEN pc.tbStatus
	WHEN lo.reportingPeriod = rp.currentReportingPeriod  THEN lo.tbStatus ELSE NULL END AS tbStatus,
	CASE WHEN rp.currentReportingPeriod = pc.preSumpReportingPeriod THEN pc.dateScreened
	WHEN lo.reportingPeriod = rp.currentReportingPeriod  THEN lo.dateOfTbScreened ELSE NULL END AS dateOfTbScreened,
	CASE WHEN rp.currentReportingPeriod = pc.preSumpReportingPeriod THEN pc.tbScreeningType
	WHEN lo.reportingPeriod = rp.currentReportingPeriod  THEN lo.tbScreeningType ELSE NULL END AS tbScreeningType
	  FROM
	FilteredLatestObservations lo
	LEFT JOIN PresumptiveCheck pc ON  pc.person_uuid = lo.person_uuid
	CROSS JOIN ReportingPeriod rp
	)
	SELECT * FROM cs ),
	tblam AS (
	  SELECT
	*
	  FROM (
	 SELECT
	 CAST(lr.date_result_reported AS DATE) AS dateOfLastTbLam,
	 lr.patient_uuid as personuuidtblam,
	 lr.result_reported as tbLamResult,
	 ROW_NUMBER () OVER (
	PARTITION BY lr.patient_uuid
	ORDER BY
	lr.date_result_reported DESC
	 ) as rank2333
	 FROM
	 laboratory_result lr
	 INNER JOIN public.laboratory_test lt on lr.test_id = lt.id
	 WHERE
	 lt.lab_test_id = 51
	 AND lr.date_result_reported IS NOT NULL
	 AND lr.date_result_reported <= :endDate
	 AND lr.date_result_reported >= '1901-01-01'
	 AND lr.result_reported is NOT NULL
	 AND lr.archived = 0
	 AND lr.facility_id = :facilityId
	) as tblam
	  WHERE
	tblam.rank2333 = 1
	),
	current_vl_result AS (SELECT * FROM (
	  SELECT CAST(ls.date_sample_collected AS DATE ) AS dateOfCurrentViralLoadSample, sm.patient_uuid as person_uuid130 , sm.facility_id as vlFacility, sm.archived as vlArchived, acode.display as viralLoadIndication, sm.result_reported as currentViralLoad,CAST(sm.date_result_reported AS DATE) as dateOfCurrentViralLoad,
	ROW_NUMBER () OVER (PARTITION BY sm.patient_uuid ORDER BY ls.date_sample_collected DESC) as rank2
	  FROM public.laboratory_result  sm
	 INNER JOIN public.laboratory_test  lt on sm.test_id = lt.id
	  INNER JOIN public.laboratory_sample ls on ls.test_id = lt.id
	 INNER JOIN public.base_application_codeset  acode on acode.id =  lt.viral_load_indication
	  WHERE lt.lab_test_id = 16 AND CAST(ls.date_sample_collected AS DATE) BETWEEN '1901-01-01' AND :endDate
	AND  lt.viral_load_indication !=719
	AND sm. date_result_reported IS NOT NULL AND CAST(sm. date_result_reported AS DATE) <= :endDate
	AND sm.result_reported is NOT NULL
	)as vl_result
	WHERE vl_result.rank2 = 1 AND vl_result.dateOfCurrentViralLoad <= :endDate
	AND (vl_result.vlArchived = 0 OR vl_result.vlArchived is null)
	AND  vl_result.vlFacility = :facilityId
	),
	labCD4 AS (SELECT * FROM (
	SELECT sm.patient_uuid AS cd4_person_uuid,  sm.result_reported as cd4Lb,sm.date_result_reported as dateOfCD4Lb, ROW_NUMBER () OVER (PARTITION BY sm.patient_uuid ORDER BY date_result_reported DESC) as rnk
	FROM public.laboratory_result  sm
	INNER JOIN public.laboratory_test  lt on sm.test_id = lt.id
	WHERE lt.lab_test_id IN (1, 50)
	AND sm. date_result_reported IS NOT NULL
	AND sm.archived = 0
	AND sm.facility_id = :facilityId
	AND CAST(sm.date_result_reported AS DATE) <= :endDate
	 )as cd4_result
	WHERE  cd4_result.rnk = 1
	),
	tb_sample_collection AS (SELECT sample.created_by,CAST(sample.date_sample_collected AS DATE) as dateOfTbSampleCollection, patient_uuid as personTbSample  FROM (
	SELECT llt.lab_test_name,sm.created_by, lt.viral_load_indication, sm.facility_id,sm.date_sample_collected, sm.patient_uuid, sm.archived, ROW_NUMBER () OVER (PARTITION BY sm.patient_uuid ORDER BY date_sample_collected DESC) as rnkk
	FROM public.laboratory_sample  sm
	  INNER JOIN public.laboratory_test lt ON lt.id = sm.test_id
	  INNER JOIN  laboratory_labtest llt on llt.id = lt.lab_test_id
	WHERE lt.lab_test_id IN (65, 66, 51, 64, 67, 72, 71, 86, 58, 73)
	 AND sm.archived = 0 AND date_sample_collected IS NOT null
	 AND sm.date_sample_collected <= :endDate
	 AND sm.facility_id = :facilityId
	 )as sample
	 WHERE sample.rnkk = 1
	),
	current_tb_result AS (WITH tb_test as (SELECT personTbResult, dateofTbDiagnosticResultReceived, dateOfTbSampleCollected, tbDiagnosticResult,
	coalesce(
	MAX(CASE WHEN lab_test_id = 66 THEN 'Chest X-ray' END) ,
	MAX(CASE WHEN lab_test_id = 65 THEN 'Gene Xpert' END) ,
	MAX(CASE WHEN lab_test_id = 51 THEN 'TB-LAM' END) ,
	MAX(CASE WHEN lab_test_id = 64 THEN 'AFB Smear Microscopy' END),
	MAX(CASE WHEN lab_test_id = 67 THEN 'Gene Xpert' END) ,
	MAX(CASE WHEN lab_test_id = 72 THEN 'TrueNAT' END) ,
	MAX(CASE WHEN lab_test_id = 71 THEN 'TB-LAM' END) ,
	MAX(CASE WHEN lab_test_id = 86 THEN 'Cobas' END) ,
	MAX(CASE WHEN lab_test_id = 73 THEN 'TB-LAMP' END) ,
	MAX(CASE WHEN lab_test_id = 58 THEN 'TB-LAM' END)
	) as tbDiagnosticTestType
	 FROM (
	SELECT sm.patient_uuid as personTbResult, CASE WHEN (CAST(lr.date_result_reported AS DATE) > :endDate AND lr.result_reported IS NOT NULL) THEN NULL ELSE lr.result_reported END  as tbDiagnosticResult,
	CASE WHEN CAST(lr.date_result_reported AS DATE) > :endDate THEN NULL ELSE CAST(lr.date_result_reported AS DATE) END  as dateofTbDiagnosticResultReceived,cast(sm.date_sample_collected as date) AS dateOfTbSampleCollected,
	lt.lab_test_id, sm.date_sample_collected, ROW_NUMBER() OVER (PARTITION BY  sm.patient_uuid ORDER BY sm.date_sample_collected DESC) AS rnkkk
	FROM laboratory_sample sm
	 INNER JOIN laboratory_test lt on lt.id = sm.test_id
	 LEFT JOIN laboratory_result lr ON lt.id = lr.test_id
	 WHERE lt.lab_test_id IN (65, 51, 64, 67, 72, 71, 86, 58, 73, 66) and sm.archived = 0 AND sm.date_sample_collected IS NOT NULL
	  AND sm.facility_id = :facilityId
	) AS tbSubQ where rnkkk = 1
	GROUP BY tbSubQ.personTbResult, tbSubQ.dateofTbDiagnosticResultReceived, tbSubQ.dateOfTbSampleCollected, tbDiagnosticResult)
	SELECT * FROM tb_test),
	tbTreatment AS (
	SELECT * FROM (SELECT
	 COALESCE(NULLIF(CAST(data->'tbIptScreening'->>'treatementType' AS text), ''), '') as tbTreatementType,
	 NULLIF(CAST(NULLIF(data->'tbIptScreening'->>'tbTreatmentStartDate', '') AS DATE), NULL) as tbTreatmentStartDate,
	 CAST(data->'tbIptScreening'->>'treatmentOutcome' AS text) as tbTreatmentOutcome,
	 NULLIF(CAST(NULLIF(data->'tbIptScreening'->>'completionDate', '') AS DATE), NULL) as tbCompletionDate,
	 person_uuid as tbTreatmentPersonUuid,
	 ROW_NUMBER() OVER ( PARTITION BY person_uuid ORDER BY date_of_observation DESC)
	FROM public.hiv_observation WHERE type = 'Chronic Care' AND date_of_observation BETWEEN '1901-01-01' AND :endDate
	AND facility_id = :facilityId and archived = 0
	) tbTreatment WHERE row_number = 1
	AND tbTreatmentStartDate IS NOT NULL),
	tbTreatmentNew AS (
	WITH tb_start AS (
	SELECT * FROM (
	SELECT
	 person_uuid AS person_uuid,
	date_of_observation as screeningDate,
	 NULLIF(CAST(NULLIF(data->'tptMonitoring'->>'tbTreatmentStartDate' , '') AS DATE), NULL) AS tbTreatmentStartDate,
	 data->'tbIptScreening'->>'tbTestResult' AS tbDiagnosticResult,
	data->'tbIptScreening'->>'chestXrayResult' as chestXrayResult,
	 data->'tbIptScreening'->>'diagnosticTestType' AS tbDiagnosticTestType,
	COALESCE(NULLIF(data->'tptMonitoring'->>'tbType',''), NULLIF(data->'tbIptScreening'->>'tbType','')) AS tbTreatmentType,
	NULLIF(CAST(NULLIF(data->'tbIptScreening'->>'dateSpecimenSent', '') AS DATE), NULL) AS specimenSentDate,
	data->'tbIptScreening'->>'status' as screeningStatus,
	data->'tbIptScreening'->>'dateOfDiagnosticTest' as dateOfDiagnosticTest,
	data->'tbIptScreening'->>'tbScreeningType' AS tbScreeningType, CAST(NULLIF(data->'tbIptScreening'->>'cadScore', '') AS INTEGER) AS cadScore,
	data->'tptMonitoring'->>'clinicallyEvaulated' AS clinicallyEvaulated,
	data->'tbIptScreening'->>'chestXrayDone' AS chestXrayDone,
	data->'tbIptScreening'->>'chestXrayResultTest' AS chestXrayResultTest,
	data->'tbIptScreening'->>'dateOfChestXrayResultTestDone' AS dateOfChestXrayResultTestDone,
	ROW_NUMBER() OVER (PARTITION BY person_uuid ORDER BY date_of_observation DESC) as rnk3
	FROM
	 hiv_observation
	WHERE archived = 0 AND date_of_observation BETWEEN '1901-01-01' AND :endDate AND
	 (
	(data->'tbIptScreening'->>'status' LIKE '%Presumptive TB'
	 or data->'tbIptScreening'->>'status' = 'No signs or symptoms of TB'))
	)  subTc WHERE rnk3 = 1 ),
	tb_completion AS (
	SELECT
	 person_uuid AS person_uuid,
	 NULLIF(CAST(NULLIF(data->'tbIptScreening'->>'completionDate', '') AS DATE), NULL)  AS completionDate,
	 data->'tbIptScreening'->>'treatmentOutcome' AS treatmentOutcome
	FROM
	 hiv_observation
	WHERE
	 (data->'tbIptScreening'->>'treatmentOutcome' IS NOT NULL AND data->'tbIptScreening'->>'treatmentOutcome' != '')
	AND archived =0 )
	SELECT
	COALESCE(ts.person_uuid, tc.person_uuid) AS person_uuid_tb,
	ts.tbTreatmentStartDate,
	COALESCE(ts.tbDiagnosticResult,ts.chestXrayResult) as tbDiagnosticResult,
	ts.tbDiagnosticTestType,
	ts.tbScreeningType,
	ts.screeningStatus,
	ts.tbTreatmentType,
	ts.screeningDate,
	ts.specimenSentDate,
	dateOfDiagnosticTest,
	tc.completionDate,
	tc.treatmentOutcome, ts.cadScore, ts.clinicallyEvaulated, ts.chestXrayDone, ts.chestXrayResultTest, ts.dateOfChestXrayResultTestDone
	FROM
	tb_start ts
	FULL OUTER JOIN
	tb_completion tc
	ON
	ts.person_uuid = tc.person_uuid  order by screeningDate desc
	),
	pharmacy_details_regimen AS (
	  select * from (
	select *, ROW_NUMBER() OVER (PARTITION BY pr1.person_uuid40 ORDER BY pr1.lastPickupDate DESC) as rnk3
	from (
	SELECT p.person_uuid as person_uuid40, COALESCE(ds_model.display, p.dsd_model_type) as dsdModel, p.visit_date as lastPickupDate,
	r.description as currentARTRegimen, rt.description as currentRegimenLine,
	p.next_appointment as nextPickupDate,
	CAST(p.refill_period /30.0 AS DECIMAL(10,1)) AS monthsOfARVRefill
	from public.hiv_art_pharmacy p
	  INNER JOIN public.hiv_art_pharmacy_regimens pr
	 ON pr.art_pharmacy_id = p.id
	  INNER JOIN public.hiv_regimen r on r.id = pr.regimens_id
	  INNER JOIN public.hiv_regimen_type rt on rt.id = r.regimen_type_id
	left JOIN base_application_codeset ds_model on ds_model.code = p.dsd_model_type
	WHERE r.regimen_type_id in (1,2,3,4,14, 16)
	  AND  p.archived = 0
	  AND  p.facility_id = :facilityId
	  AND  p.visit_date >= '1901-01-01'
	  AND  p.visit_date  <= :endDate
	 ) as pr1
	) as pr2
	  where pr2.rnk3 = 1
	),
	negativeTbDiagnosticResults AS (
	SELECT sm.patient_uuid as personTbResult, CASE WHEN (CAST(lr.date_result_reported AS DATE) > :endDate AND lr.result_reported IS NOT NULL) THEN NULL ELSE lr.result_reported END  as tbDiagnosticResult,
	CASE WHEN CAST(lr.date_result_reported AS DATE) > :endDate THEN NULL ELSE CAST(lr.date_result_reported AS DATE) END  as dateofTbDiagnosticResultReceived,cast(sm.date_sample_collected as date) AS dateOfTbSampleCollected,
	lt.lab_test_id, sm.date_sample_collected, ROW_NUMBER() OVER (PARTITION BY  sm.patient_uuid ORDER BY sm.date_sample_collected DESC) AS rnkkk
	FROM laboratory_sample sm
	 INNER JOIN laboratory_test lt on lt.id = sm.test_id
	 LEFT JOIN laboratory_result lr ON lt.id = lr.test_id
	 WHERE lt.lab_test_id IN (86, 65, 67, 64, 58, 51, 73, 72, 71) and sm.archived = 0 AND sm.date_sample_collected IS NOT NULL AND (lr.result_reported ILIKE '%negative%' OR lr.result_reported ILIKE '%MTB not detected%')
	),
	-- Peter Start
	positiveTbDiagnosticResults AS (
		SELECT
			sm.patient_uuid as personTbResult,
			CASE WHEN (
					CAST(lr.date_result_reported AS DATE) > :endDate AND lr.result_reported IS NOT NULL
				) THEN NULL
				ELSE lr.result_reported END as tbDiagnosticResult,
			CASE WHEN CAST(lr.date_result_reported AS DATE) > :endDate THEN NULL
				ELSE CAST(lr.date_result_reported AS DATE) END as dateofTbDiagnosticResultReceived,
			cast(sm.date_sample_collected as date) AS dateOfTbSampleCollected,
			lt.lab_test_id,
			sm.date_sample_collected,
			ROW_NUMBER() OVER (
				PARTITION BY sm.patient_uuid
				ORDER BY
					sm.date_sample_collected DESC) AS rnkkk
		FROM
			laboratory_sample sm
			INNER JOIN laboratory_test lt on lt.id = sm.test_id
			LEFT JOIN laboratory_result lr ON lt.id = lr.test_id
		WHERE
			lt.lab_test_id IN (86, 65, 67, 64, 58, 51, 73, 72, 71)
			and sm.archived = 0
			AND sm.date_sample_collected IS NOT NULL
			AND (
				lr.result_reported ILIKE '%MTB detected%'
				OR lr.result_reported ILIKE '%MTB trace RIF resistance indeterminate%'
			)
	),
		pharmacy_tpt_data AS (
		SELECT
			person_uuid AS pharm_person_uuid,
			MAX(CASE WHEN h.ipt_type = 'IPT_TYPE_START_INITIATION' THEN visit_date END) AS pharm_tpt_initiation_date,
			MAX(visit_date) AS pharm_tpt_any_refill_date,

			MAX(CASE WHEN h.ipt_type = 'IPT_TYPE_START_INITIATION' AND h.ipt ->> 'drugName' = 'Isoniazid-(INH) 300mg' THEN visit_date END) AS pharm_6h_start_date,
			MAX(CASE WHEN h.ipt ->> 'drugName' = 'Isoniazid-(INH) 300mg' THEN visit_date END) AS pharm_6h_any_date,

			MAX(CASE WHEN h.ipt_type = 'IPT_TYPE_START_INITIATION' AND h.ipt ->> 'drugName' = 'Isoniazid and Rifapentine-(3HP)' THEN visit_date END) AS pharm_3hp_start_date,
			MAX(CASE WHEN h.ipt ->> 'drugName' = 'Isoniazid and Rifapentine-(3HP)' THEN visit_date END) AS pharm_3hp_any_date,

			MAX(CASE WHEN h.ipt_type = 'IPT_TYPE_START_INITIATION' AND h.ipt ->> 'drugName' = 'Isoniazid and Rifampicin-(3HR)' THEN visit_date END) AS pharm_3rh_start_date,
			MAX(CASE WHEN h.ipt ->> 'drugName' = 'Isoniazid and Rifampicin-(3HR)' THEN visit_date END) AS pharm_3rh_any_date
		FROM
			public.hiv_art_pharmacy h
		WHERE
			h.archived = 0
			AND h.facility_id = :facilityId
			AND h.visit_date <= '2026-12-31'
		GROUP BY
			h.person_uuid
	),

	-- Peter End
	eac as (SELECT * FROM (SELECT enrolledEac.facility_id, enrolledEac.person_uuid person_uuid50, enrolledEac.uuid,
	firstEac.sessionDate dateOfCommencementOfEAC,
	(
	CASE WHEN eacSession.status = 'SIXTH EAC' THEN 5
	    WHEN eacSession.status = 'FIFTH EAC' THEN 4
	    WHEN (postEacVl.date_sample_collected IS NOT NULL AND postEacVl.date_sample_collected > thirdEac.sessionDate) OR eacSession.status = 'FOURTH EAC' THEN 3
	    WHEN eacSession.status = 'THIRD EAC' THEN 2
	    WHEN eacSession.status = 'SECOND EAC' THEN 1
	    WHEN eacSession.status = 'FIRST EAC' THEN 0
	END) AS numberOfEACSessionCompleted,
	(CASE WHEN eacSession.status = 'SIXTH EAC' THEN COALESCE(fifthEac.sessionDate, fourthEac.sessionDate, thirdEac.sessionDate, secondEac.sessionDate, firstEac.sessionDate)
	    WHEN eacSession.status = 'FIFTH EAC' THEN COALESCE(fifthEac.sessionDate, fourthEac.sessionDate, thirdEac.sessionDate, secondEac.sessionDate, firstEac.sessionDate)
	    WHEN eacSession.status = 'FOURTH EAC' THEN COALESCE(postEacVl.date_sample_collected, fourthEac.sessionDate, thirdEac.sessionDate, secondEac.sessionDate, firstEac.sessionDate)
	    WHEN eacSession.status = 'THIRD EAC' THEN COALESCE(postEacVl.date_sample_collected, thirdEac.sessionDate, secondEac.sessionDate, firstEac.sessionDate)
	    WHEN eacSession.status = 'SECOND EAC' THEN  COALESCE(secondEac.sessionDate,firstEac.sessionDate)
	    WHEN eacSession.status = 'FIRST EAC' THEN NULL END) AS dateOfLastEACSessionCompleted,
	COALESCE (fifthEac.sessionDate,sixthEac.sessionDate) dateOfExtendEACCompletion,
	(CASE WHEN postEacVl.date_sample_collected >= thirdEac.sessionDate  THEN postEacVl.date_sample_collected END) dateOfRepeatViralLoadEACSampleCollection, (CASE WHEN postEacVl.date_sample_collected >= thirdEac.sessionDate THEN postEacVl.result_reported END) repeatViralLoadResult,
	(CASE WHEN postEacVl.date_sample_collected >= thirdEac.sessionDate THEN postEacVl.date_result_reported END) dateOfRepeatViralLoadResult, eacSession.status, eacSession.eac_session_date,
	ROW_NUMBER () OVER (PARTITION BY enrolledEac.person_uuid ORDER BY firstEac.sessionDate DESC) as rowkk
	FROM
	hiv_eac enrolledEac
	INNER JOIN (
	SELECT person_uuid, eac_id, eac_session_date, status, ROW_NUMBER() OVER (PARTITION BY person_uuid ORDER BY eac_session_date DESC, eac_id) eacRank,
	COUNT(*) OVER (PARTITION BY eac_id, person_uuid) AS eacCount
	FROM hiv_eac_session
	WHERE archived = 0 AND eac_session_date BETWEEN '1901-01-01' AND :endDate
	) eacSession ON eacSession.eac_id = enrolledEac.uuid AND eacSession.eacRank = 1
	LEFT JOIN (
	SELECT person_uuid, eac_id, eac_session_date sessionDate, status FROM hiv_eac_session WHERE archived = 0 AND status = 'FIRST EAC'
	) firstEac ON firstEac.eac_id = eacSession.eac_id
	LEFT JOIN (
	SELECT person_uuid, eac_id, eac_session_date sessionDate, status FROM hiv_eac_session WHERE archived = 0 AND status = 'SECOND EAC'
	) secondEac ON secondEac.eac_id = eacSession.eac_id
	LEFT JOIN (
	SELECT person_uuid, eac_id, eac_session_date sessionDate, status FROM hiv_eac_session WHERE archived = 0 AND status = 'THIRD EAC'
	) thirdEac ON thirdEac.eac_id = eacSession.eac_id
	LEFT JOIN (
	SELECT person_uuid, eac_id, eac_session_date sessionDate, status FROM hiv_eac_session WHERE archived = 0 AND status = 'FOURTH EAC'
	) fourthEac ON fourthEac.eac_id = eacSession.eac_id
	LEFT JOIN (
	SELECT person_uuid, eac_id, eac_session_date sessionDate, status FROM hiv_eac_session WHERE archived = 0 AND status = 'FIFTH EAC'
	) fifthEac ON fifthEac.eac_id = eacSession.eac_id
	LEFT JOIN (
	SELECT person_uuid, eac_id, eac_session_date sessionDate, status FROM hiv_eac_session WHERE archived = 0 AND status = 'SIXTH EAC'
	) sixthEac ON sixthEac.eac_id = eacSession.eac_id
	LEFT JOIN (select * from(
	SELECT CAST(ls.date_sample_collected AS DATE ) AS date_sample_collected, ls.patient_uuid as patient_uuid , ls.facility_id as vlFacility, ls.archived as vlArchived, acode.display as viralLoadIndication,
	sm.result_reported as result_reported, CAST(sm.date_result_reported AS DATE) as date_result_reported,
	ROW_NUMBER () OVER (PARTITION BY ls.patient_uuid ORDER BY ls.date_sample_collected DESC) as row
	FROM public.laboratory_sample  ls
	INNER JOIN public.laboratory_test  lt on ls.test_id = lt.id AND lt.archived = 0
	INNER JOIN public.base_application_codeset  acode on acode.id =  lt.viral_load_indication
	LEFT JOIN public.laboratory_result sm ON sm.test_id = ls.test_id AND sm.archived = 0
	WHERE  lt.lab_test_id = 16 AND ls.archived = 0 AND CAST(ls.date_sample_collected AS DATE) BETWEEN '1901-01-01' AND :endDate
	AND  lt.viral_load_indication IN (302, 305, 304) AND (sm.date_result_reported IS NULL OR CAST(sm.date_result_reported AS DATE) <= :endDate)
	) pe where row = 1
	) postEacVl ON postEacVl.patient_uuid = enrolledEac.person_uuid
	WHERE archived = 0 AND facility_id = :facilityId)finalEAC WHERE rowkk = 1),
	dsd1 as (
	select person_uuid as person_uuid_dsd_1, dateOfDevolvement, modelDevolvedTo
	from (select d.person_uuid, d.date_devolved as dateOfDevolvement, bmt.display as modelDevolvedTo,
	ROW_NUMBER() OVER (PARTITION BY d.person_uuid ORDER BY d.date_devolved ASC ) AS row from dsd_devolvement d
	left join base_application_codeset bmt on bmt.code = d.dsd_type
	where d.archived = 0 and d.date_devolved between  '1901-01-01' and :endDate) d1 where row = 1),
	dsd2 as (
	select d2.person_uuid as person_uuid_dsd_2, d2.dateOfCurrentDSD, d2.currentDSDModel, d2.dateReturnToSite, bac.display as currentDsdOutlet, dsdOutlet
	from (select d.person_uuid, d.date_devolved as dateOfCurrentDSD, bmt.display as currentDSDModel, d.date_return_to_site AS dateReturnToSite, outlet_name as dsdOutlet,
	 ROW_NUMBER() OVER (PARTITION BY d.person_uuid ORDER BY d.date_devolved DESC ) AS row from dsd_devolvement d
	left join base_application_codeset bmt on bmt.code = d.dsd_type
	where d.archived = 0 and d.date_devolved between '1901-01-01' and :endDate) d2
	left join base_application_codeset bac on bac.code = d2.dsdOutlet where d2.row = 1),
	biometric AS (
	SELECT
	DISTINCT ON (he.person_uuid) he.person_uuid AS person_uuid60,
	biometric_count.enrollment_date AS dateBiometricsEnrolled,
	biometric_count.count AS numberOfFingersCaptured,
	recapture_count.recapture_date AS dateBiometricsRecaptured,
	recapture_count.count AS numberOfFingersRecaptured,
	bst.biometric_status AS biometricStatus,
	bst.status_date
	FROM
	hiv_enrollment_commencement he
	LEFT JOIN (SELECT  b.person_uuid, CASE WHEN COUNT(b.person_uuid) > 10 THEN 10 ELSE COUNT(b.person_uuid) END,
	MAX(enrollment_date) enrollment_date
	  FROM
	biometric b
	  WHERE archived = 0 AND (recapture = 0 or recapture is null)
	  GROUP BY b.person_uuid
	) biometric_count ON biometric_count.person_uuid = he.person_uuid
	LEFT JOIN (
	SELECT b.person_uuid, max_capture.max_capture_date AS recapture_date, b.recapture,
	 CASE WHEN COUNT(b.person_uuid) > 10 THEN 10 ELSE COUNT(b.person_uuid) END
	FROM biometric b
	LEFT JOIN (select person_uuid,max(enrollment_date) max_capture_date from biometric group by person_uuid) max_capture
	ON b.person_uuid=max_capture.person_uuid
	where b.enrollment_date=max_capture.max_capture_date AND b.archived=0 AND b.recapture !=0 and b.recapture is NOT null
	group by 1,2,3
	order by b.person_uuid
	) recapture_count ON recapture_count.person_uuid = he.person_uuid
	LEFT JOIN (
	SELECT DISTINCT ON (person_id) person_id, biometric_status,
	MAX(status_date) OVER (PARTITION BY person_id ORDER BY status_date DESC) AS status_date
	FROM hiv_status_tracker
	WHERE archived=0 AND facility_id=:facilityId
	) bst ON bst.person_id = he.person_uuid
	WHERE he.archived = 0),
	current_regimen AS (SELECT DISTINCT ON (regiment_table.person_uuid) regiment_table.person_uuid AS person_uuid70,
	 start_or_regimen AS dateOfCurrentRegimen,
	 regiment_table.max_visit_date,
	 regiment_table.regimen
	  FROM
	 (SELECT MIN(visit_date) start_or_regimen, MAX(visit_date) max_visit_date, regimen, person_uuid
	 FROM
	  ( SELECT hap.id, hap.person_uuid, hap.visit_date, hivreg.description AS regimen, ROW_NUMBER() OVER(ORDER BY person_uuid, visit_date) rn1,
	ROW_NUMBER() OVER(PARTITION BY hivreg.description ORDER BY person_uuid, visit_date) rn2
	 FROM
	public.hiv_art_pharmacy AS hap
	  INNER JOIN (SELECT
	 MAX(hapr.id) AS id,
	 art_pharmacy_id,
	 regimens_id,
	 hr.description
	  FROM
	 public.hiv_art_pharmacy_regimens AS hapr
	INNER JOIN hiv_regimen AS hr ON hapr.regimens_id = hr.id
	  WHERE
	hr.regimen_type_id IN (1,2,3,4,14, 16)
	  GROUP BY
	 art_pharmacy_id, regimens_id, hr.description ) AS hapr ON hap.id = hapr.art_pharmacy_id and hap.archived=0
	  INNER JOIN hiv_regimen AS hivreg ON hapr.regimens_id = hivreg.id
	  INNER JOIN hiv_regimen_type AS hivregtype ON hivreg.regimen_type_id = hivregtype.id
	  AND hivreg.regimen_type_id IN (1,2,3,4,14,16) AND hap.visit_date BETWEEN '1901-01-01' AND :endDate
	 ORDER BY person_uuid, visit_date) t
	GROUP BY person_uuid, regimen, rn1 - rn2 ORDER BY
	  MIN(visit_date)
	 ) AS regiment_table
	INNER JOIN (
	SELECT
	  DISTINCT MAX(visit_date) AS max_visit_date,
	 person_uuid
	FROM hiv_art_pharmacy hap
	INNER JOIN hiv_art_pharmacy_regimens hapr ON hapr.art_pharmacy_id = hap.id
	INNER JOIN hiv_regimen AS hr ON hapr.regimens_id = hr.id
	WHERE hr.regimen_type_id IN (1,2,3,4,14, 16) AND hap.archived = 0 AND hap.visit_date BETWEEN '1901-01-01' AND :endDate
	GROUP BY
	  person_uuid
	 ) AS hap ON regiment_table.person_uuid = hap.person_uuid
	  WHERE
	regiment_table.max_visit_date = hap.max_visit_date
	  GROUP BY
	 regiment_table.person_uuid,
	 regiment_table.regimen,
	 regiment_table.max_visit_date,
	 start_or_regimen),
	iptNew AS (WITH tpt_completed AS (
	SELECT * FROM (
	SELECT person_uuid AS person_uuid, data->'tptMonitoring'->>'endedTpt' AS endedTpt, NULLIF(CAST(NULLIF(data->'tptMonitoring'->>'dateTptEnded', '') AS DATE), NULL) AS tptCompletionDate,
	 data->'tptMonitoring'->>'outComeOfIpt' AS tptCompletionStatus, data->'tbIptScreening'->>'outcome' AS completion_tptPreventionOutcome,
	 ROW_NUMBER () OVER (PARTITION BY person_uuid ORDER BY date_of_observation  DESC) rowNum
	FROM hiv_observation
	WHERE data->'tptMonitoring'->>'endedTpt' = 'Yes' AND data->'tbIptScreening'->>'outcome' IS NOT NULL AND data->'tbIptScreening'->>'outcome' != '' AND data->'tptMonitoring'->>'outComeOfIpt' IS NOT NULL AND data->'tptMonitoring'->>'outComeOfIpt' !=''
	 AND archived = 0 ) subTc WHERE rowNum = 1
	),
	pt_screened AS (SELECT person_uuid AS person_uuid, data->'tptMonitoring'->>'tptRegimen' AS tptType, NULLIF(CAST(NULLIF(data->'tptMonitoring'->>'dateTptStarted', '') AS DATE), NULL) AS tptStartDate,
	 data->'tptMonitoring'->>'eligibilityTpt' AS eligibilityTpt
	FROM hiv_observation
	WHERE (data->'tptMonitoring'->>'eligibilityTpt' IS NOT NULL AND  data->'tptMonitoring'->>'eligibilityTpt' != '')
	 AND (data->'tbIptScreening'->>'outcome' != 'Currently on TPT') )
	SELECT COALESCE(tc.person_uuid, ts.person_uuid) AS person_uuid, ts.tptType, ts.tptStartDate, ts.eligibilityTpt, tc.endedTpt, tc.tptCompletionDate, tc.tptCompletionStatus
	FROM
	pt_screened ts
	FULL OUTER JOIN
	tpt_completed tc
	ON
	ts.person_uuid = tc.person_uuid),
	ipt as (
	with ipt_c as ( select person_uuid, date_completed as iptCompletionDate, iptCompletionStatus from (
	select person_uuid, cast(ipt->>'dateCompleted' as date) as date_completed,
	COALESCE(NULLIF(CAST(ipt->>'completionStatus' AS text), ''), '') AS iptCompletionStatus,
	row_number () over (partition by person_uuid order by cast(ipt->>'dateCompleted' as date) desc) as rnk
	from hiv_art_pharmacy where (ipt->>'dateCompleted' is not null and ipt->>'dateCompleted' != 'null' and ipt->>'dateCompleted' != '' AND TRIM(ipt->>'dateCompleted') <> '')
	and archived = 0 AND ipt->>'completionStatus' != '' AND ipt->>'completionStatus' != 'null' AND ipt->>'completionStatus' <> '') ic where ic.rnk = 1),
	ipt_s as (SELECT person_uuid, visit_date as dateOfIptStart, regimen_name as iptType
	FROM (SELECT h.person_uuid, h.visit_date, CAST(pharmacy_object ->> 'regimenName' AS VARCHAR) AS regimen_name,
	ROW_NUMBER() OVER (PARTITION BY h.person_uuid ORDER BY h.visit_date ASC) AS rnk
	FROM hiv_art_pharmacy h
	INNER JOIN jsonb_array_elements(h.extra -> 'regimens') WITH ORDINALITY p(pharmacy_object) ON TRUE
	INNER JOIN hiv_regimen hr ON hr.description = CAST(p.pharmacy_object ->> 'regimenName' AS VARCHAR)
	INNER JOIN hiv_regimen_type hrt ON hrt.id = hr.regimen_type_id  AND hrt.id IN (15, 9) AND hrt.id NOT IN (1,2,3,4,14, 16)
	WHERE hrt.id IN (15, 9) AND h.archived = 0 AND hr.description ILIKE '%Isoniazid%'
	) AS ic WHERE ic.rnk = 1 ),
	ipt_c_cs as (
	SELECT person_uuid, iptStartDate, iptCompletionSCS, iptCompletionDSC
	FROM ( SELECT person_uuid,  CASE WHEN (data->'tbIptScreening'->>'dateTPTStart') IS NULL OR (data->'tbIptScreening'->>'dateTPTStart') = ''
	OR (data->'tbIptScreening'->>'dateTPTStart') = ' '  THEN NULL ELSE CAST((data->'tbIptScreening'->>'dateTPTStart') AS DATE) END as iptStartDate,
	data->'tptMonitoring'->>'outComeOfIpt' as iptCompletionSCS,
	CASE WHEN (data->'tptMonitoring'->>'date') = 'null' OR (data->'tptMonitoring'->>'date') = '' OR (data->'tptMonitoring'->>'date') = ' '  THEN NULL
	 ELSE cast(data->'tptMonitoring'->>'date' as date)  END as iptCompletionDSC, ROW_NUMBER() OVER (PARTITION BY person_uuid ORDER BY
	 CASE WHEN (data->'tptMonitoring'->>'date') = 'null' OR (data->'tptMonitoring'->>'date') = '' OR (data->'tptMonitoring'->>'date') = ' '  THEN NULL ELSE cast(data->'tptMonitoring'->>'date' as date) END  DESC) AS ipt_c_sc_rnk
	FROM hiv_observation
	WHERE type = 'Chronic Care'
	AND archived = 0
	AND (data->'tptMonitoring'->>'date') IS NOT NULL
	AND (data->'tptMonitoring'->>'date') != 'null'
	) AS ipt_ccs
	WHERE ipt_c_sc_rnk = 1)
	select ipt_s.person_uuid as personuuid80, (CASE WHEN coalesce(ipt_c_cs.iptCompletionDSC, ipt_c.iptCompletionDate) > :endDate THEN NULL ELSE coalesce(ipt_c_cs.iptCompletionDSC, ipt_c.iptCompletionDate) END) as iptCompletionDate,
	(CASE WHEN coalesce(ipt_c_cs.iptCompletionDSC, ipt_c.iptCompletionDate) > :endDate THEN NULL ELSE coalesce(ipt_c_cs.iptCompletionSCS, ipt_c.iptCompletionStatus) END) as iptCompletionStatus, COALESCE(ipt_s.dateOfIptStart, ipt_c_cs.iptStartDate) AS dateOfIptStart, ipt_s.iptType
	from ipt_s
	left join ipt_c on ipt_s.person_uuid = ipt_c.person_uuid
	left join ipt_c_cs on ipt_s.person_uuid = ipt_c_cs.person_uuid ),
	ipt_s as ( SELECT person_uuid, visit_date as dateOfIptStart, regimen_name as iptType
	FROM ( SELECT h.person_uuid, h.visit_date, CAST(pharmacy_object ->> 'regimenName' AS VARCHAR) AS regimen_name,
	ROW_NUMBER() OVER (PARTITION BY h.person_uuid ORDER BY h.visit_date ASC) AS rnk
	FROM hiv_art_pharmacy h
	INNER JOIN jsonb_array_elements(h.extra -> 'regimens') WITH ORDINALITY p(pharmacy_object) ON TRUE
	INNER JOIN hiv_regimen hr ON hr.description = CAST(p.pharmacy_object ->> 'regimenName' AS VARCHAR)
	INNER JOIN hiv_regimen_type hrt ON hrt.id = hr.regimen_type_id  AND hrt.id IN (15) AND hrt.id NOT IN (1,2,3,4,14, 16)
	WHERE hrt.id IN (15) AND h.archived = 0 AND hr.description ILIKE '%Isoniazid%'
	) AS ic WHERE ic.rnk = 1 ),
	 cervical_cancer AS (select * from (select  ho.person_uuid AS person_uuid90, ho.date_of_observation AS dateOfCervicalCancerScreening,
	ho.data ->> 'screenTreatmentMethodDate' AS treatmentMethodDate,cc_type.display AS cervicalCancerScreeningType,
	-- Peter Start
	cc_type.code AS cervicalCancerScreeningTypeCode,
	cc_trtm.code AS cervicalCancerTreatmentScreenedCode,
	-- Peter End
	cc_method.display AS cervicalCancerScreeningMethod, cc_trtm.display AS cervicalCancerTreatmentScreened,
	cc_result.display AS resultOfCervicalCancerScreening,
	ROW_NUMBER() OVER (PARTITION BY ho.person_uuid ORDER BY ho.date_of_observation DESC) AS row
	from hiv_observation ho
	LEFT JOIN base_application_codeset cc_type ON cc_type.code = CAST(ho.data ->> 'screenType' AS VARCHAR)
	 LEFT JOIN base_application_codeset cc_method ON cc_method.code = CAST(ho.data ->> 'screenMethod' AS VARCHAR)
	 LEFT JOIN base_application_codeset cc_result ON cc_result.code = CAST(ho.data ->> 'screeningResult' AS VARCHAR)
	 LEFT JOIN base_application_codeset cc_trtm ON cc_trtm.code = CAST(ho.data ->> 'screenTreatment' AS VARCHAR)
	where ho.archived = 0 and type = 'Cervical cancer') as cc where row = 1),
	previous_previous AS (SELECT person_uuid AS prePrePersonUuid,
	 (CASE
	WHEN hiv_status ILIKE '%DEATH%' OR hiv_status ILIKE '%Died%' THEN 'Died'
	WHEN( status_date > maxdate AND (hiv_status ILIKE '%stop%' OR hiv_status ILIKE '%out%' OR hiv_status ILIKE '%Invalid %' OR hiv_status ILIKE '%ART Transfer In%'))
	 THEN hiv_status
	ELSE status
	END) AS status,
	 (CASE
	WHEN hiv_status ILIKE '%DEATH%' OR hiv_status ILIKE '%Died%'  THEN status_date
	WHEN(status_date > maxdate AND (hiv_status ILIKE '%stop%' OR hiv_status ILIKE '%out%' OR hiv_status ILIKE '%Invalid %' OR hiv_status ILIKE '%ART Transfer In%')) THEN status_date
	ELSE visit_date
	END
	) AS status_date,
	 cause_of_death, va_cause_of_death
	 FROM (
	SELECT
	  pharmacy.person_uuid,
	  pharmacy.visit_date maxdate,
	  stat.hiv_status,
	  stat.cause_of_death,
	  stat.va_cause_of_death,
	  stat.status_date,
	(CASE
	  WHEN pharmacy.visit_date + pharmacy.refill_period + INTERVAL '29 day' <= :previousPreviousQuarterEnd THEN 'IIT'
	  ELSE 'Active'
	  END
	) status,
	 (CASE
	  WHEN pharmacy.visit_date + pharmacy.refill_period + INTERVAL '29 day' <= :previousPreviousQuarterEnd THEN pharmacy.visit_date + pharmacy.refill_period + INTERVAL '29 day'
	  ELSE pharmacy.visit_date
	  END) AS visit_date
	FROM (
	  SELECT ph.person_uuid, ph.visit_date, ph.refill_period,ROW_NUMBER() OVER (PARTITION BY ph.person_uuid ORDER BY ph.visit_date DESC ) AS rn
	  FROM hiv_art_pharmacy ph
	  INNER JOIN hiv_enrollment_commencement h ON h.person_uuid = ph.person_uuid AND h.archived = 0
	  INNER JOIN public.hiv_art_pharmacy_regimens pr ON pr.art_pharmacy_id = ph.id
	  INNER JOIN public.hiv_regimen r ON r.id = pr.regimens_id
	  INNER JOIN public.hiv_regimen_type rt ON rt.id = r.regimen_type_id
	  WHERE r.regimen_type_id IN (1,2,3,4,14,16) AND ph.archived = 0
	    AND ph.visit_date <= :previousPreviousQuarterEnd
	) AS pharmacy
	LEFT JOIN (
	  SELECT
	    status.person_id, status.status_date, status.hiv_status, status.cause_of_death, status.va_cause_of_death
	  FROM (
	    SELECT
	      hst.person_id, hst.status_date, hst.hiv_status, hst.cause_of_death,
	      hst.va_cause_of_death,ROW_NUMBER() OVER (PARTITION BY hst.person_id ORDER BY hst.status_date DESC ) AS rn
	    FROM hiv_status_tracker hst
	    WHERE hst.archived = 0
	      AND hst.status_date <=:previousPreviousQuarterEnd
	  ) AS status
	  WHERE status.rn = 1
	) AS stat
	  ON stat.person_id = pharmacy.person_uuid
	WHERE pharmacy.rn = 1) statuss),
	previous AS (SELECT person_uuid AS prePersonUuid,
	 (CASE
	WHEN hiv_status ILIKE '%DEATH%' OR hiv_status ILIKE '%Died%' THEN 'Died'
	WHEN( status_date > maxdate AND (hiv_status ILIKE '%stop%' OR hiv_status ILIKE '%out%' OR hiv_status ILIKE '%Invalid %' OR hiv_status ILIKE '%ART Transfer In%'))
	 THEN hiv_status
	ELSE status
	END) AS status,
	 (CASE
	WHEN hiv_status ILIKE '%DEATH%' OR hiv_status ILIKE '%Died%'  THEN status_date
	WHEN(status_date > maxdate AND (hiv_status ILIKE '%stop%' OR hiv_status ILIKE '%out%' OR hiv_status ILIKE '%Invalid %' OR hiv_status ILIKE '%ART Transfer In%')) THEN status_date
	ELSE visit_date
	END
	) AS status_date,
	 cause_of_death, va_cause_of_death
	 FROM (
	SELECT
	  pharmacy.person_uuid,
	  pharmacy.visit_date maxdate,
	  stat.hiv_status,
	  stat.cause_of_death,
	  stat.va_cause_of_death,
	  stat.status_date,
	(CASE
	  WHEN pharmacy.visit_date + pharmacy.refill_period + INTERVAL '29 day' <= :previousQuarterEnd THEN 'IIT'
	  ELSE 'Active'
	  END
	) status,
	 (CASE
	  WHEN pharmacy.visit_date + pharmacy.refill_period + INTERVAL '29 day' <= :previousQuarterEnd THEN pharmacy.visit_date + pharmacy.refill_period + INTERVAL '29 day'
	  ELSE pharmacy.visit_date
	  END) AS visit_date
	FROM (
	  SELECT ph.person_uuid, ph.visit_date, ph.refill_period,ROW_NUMBER() OVER (PARTITION BY ph.person_uuid ORDER BY ph.visit_date DESC ) AS rn
	  FROM hiv_art_pharmacy ph
	  INNER JOIN hiv_enrollment_commencement h ON h.person_uuid = ph.person_uuid AND h.archived = 0
	  INNER JOIN public.hiv_art_pharmacy_regimens pr ON pr.art_pharmacy_id = ph.id
	  INNER JOIN public.hiv_regimen r ON r.id = pr.regimens_id
	  INNER JOIN public.hiv_regimen_type rt ON rt.id = r.regimen_type_id
	  WHERE r.regimen_type_id IN (1,2,3,4,14,16) AND ph.archived = 0
	    AND ph.visit_date <= :previousQuarterEnd
	) AS pharmacy
	LEFT JOIN (
	  SELECT
	    status.person_id, status.status_date, status.hiv_status, status.cause_of_death, status.va_cause_of_death
	  FROM (
	    SELECT
	      hst.person_id, hst.status_date, hst.hiv_status, hst.cause_of_death,
	      hst.va_cause_of_death,ROW_NUMBER() OVER (PARTITION BY hst.person_id ORDER BY hst.status_date DESC ) AS rn
	    FROM hiv_status_tracker hst
	    WHERE hst.archived = 0
	      AND hst.status_date <= :previousQuarterEnd
	  ) AS status
	  WHERE status.rn = 1
	) AS stat
	  ON stat.person_id = pharmacy.person_uuid
	WHERE pharmacy.rn = 1) statuss),
	current_status AS (SELECT person_uuid AS cuPersonUuid,
	 (CASE
	WHEN hiv_status ILIKE '%DEATH%' OR hiv_status ILIKE '%Died%' THEN 'Died'
	WHEN( status_date >= maxdate AND (hiv_status ILIKE '%stop%' OR hiv_status ILIKE '%out%' OR hiv_status ILIKE '%Invalid %' OR hiv_status ILIKE '%ART Transfer In%'))
	 THEN hiv_status
	ELSE status
	END) AS status,
	 (CASE
	WHEN hiv_status ILIKE '%DEATH%' OR hiv_status ILIKE '%Died%'  THEN status_date
	WHEN(status_date >= maxdate AND (hiv_status ILIKE '%stop%' OR hiv_status ILIKE '%out%' OR hiv_status ILIKE '%Invalid %' OR hiv_status ILIKE '%ART Transfer In%')) THEN status_date
	ELSE visit_date
	END
	) AS status_date,
	 cause_of_death, va_cause_of_death
	 FROM (
	SELECT
	  pharmacy.person_uuid,
	  pharmacy.visit_date maxdate,
	  stat.hiv_status,
	  stat.cause_of_death,
	  stat.va_cause_of_death,
	  stat.status_date,
	(CASE
	  WHEN pharmacy.visit_date + pharmacy.refill_period + INTERVAL '29 day' <= :endDate THEN 'IIT'
	  ELSE 'Active'
	  END
	) status,
	 (CASE
	  WHEN pharmacy.visit_date + pharmacy.refill_period + INTERVAL '29 day' <= :endDate THEN pharmacy.visit_date + pharmacy.refill_period + INTERVAL '29 day'
	  ELSE pharmacy.visit_date
	  END) AS visit_date
	FROM (
	  SELECT ph.person_uuid, ph.visit_date, ph.refill_period,ROW_NUMBER() OVER (PARTITION BY ph.person_uuid ORDER BY ph.visit_date DESC ) AS rn
	  FROM hiv_art_pharmacy ph
	  INNER JOIN hiv_enrollment_commencement h ON h.person_uuid = ph.person_uuid AND h.archived = 0
	  INNER JOIN public.hiv_art_pharmacy_regimens pr ON pr.art_pharmacy_id = ph.id
	  INNER JOIN public.hiv_regimen r ON r.id = pr.regimens_id
	  INNER JOIN public.hiv_regimen_type rt ON rt.id = r.regimen_type_id
	  WHERE r.regimen_type_id IN (1,2,3,4,14,16) AND ph.archived = 0
	    AND ph.visit_date <= :endDate
	) AS pharmacy
	LEFT JOIN (
	  SELECT
	    status.person_id, status.status_date, status.hiv_status, status.cause_of_death, status.va_cause_of_death
	  FROM (
	    SELECT
	      hst.person_id, hst.status_date, hst.hiv_status, hst.cause_of_death,
	      hst.va_cause_of_death,ROW_NUMBER() OVER (PARTITION BY hst.person_id ORDER BY hst.status_date DESC ) AS rn
	    FROM hiv_status_tracker hst
	    WHERE hst.archived = 0
	      AND hst.status_date <= :endDate
	  ) AS status
	  WHERE status.rn = 1
	) AS stat
	  ON stat.person_id = pharmacy.person_uuid
	WHERE pharmacy.rn = 1) statuss
	),
	naive_vl_data AS (SELECT pp.uuid AS nvl_person_uuid, EXTRACT(YEAR FROM AGE(:endDate, pp.date_of_birth) ) as age, ph.visit_date, ph.regimen
	  FROM patient_person pp
	 INNER JOIN (SELECT DISTINCT * FROM (SELECT pharm.*,
	 ROW_NUMBER() OVER (PARTITION BY pharm.person_uuid ORDER BY pharm.visit_date DESC)
	 FROM
	(SELECT DISTINCT * FROM hiv_art_pharmacy hap
	  INNER JOIN hiv_art_pharmacy_regimens hapr
	  INNER JOIN hiv_regimen hr ON hr.id=hapr.regimens_id
	  INNER JOIN hiv_regimen_type hrt ON hrt.id=hr.regimen_type_id
	  INNER JOIN hiv_regimen_resolver hrr ON hrr.regimensys=hr.description
	 ON hapr.art_pharmacy_id=hap.id
	 WHERE hap.archived=0 AND hrt.id IN (1,2,3,4,14, 16) AND hap.facility_id = :facilityId ) pharm
	)ph WHERE ph.row_number=1
	  )ph ON ph.person_uuid=pp.uuid
	  WHERE pp.uuid NOT IN (
	 SELECT patient_uuid FROM (
	 SELECT COUNT(ls.patient_uuid), ls.patient_uuid FROM laboratory_sample ls
	  INNER JOIN laboratory_test lt ON lt.id=ls.test_id AND lt.lab_test_id=16
	 WHERE ls.archived=0 AND ls.facility_id=:facilityId
	 GROUP BY ls.patient_uuid)t )
	),
	crytococal_antigen as (
	 select * from
	(select DISTINCT ON (lr.patient_uuid) lr.patient_uuid as personuuid12,
	 CAST(lr.date_result_reported AS DATE) AS dateOfLastCrytococalAntigen,
	 lr.result_reported AS lastCrytococalAntigen ,
	 ROW_NUMBER() OVER (
	PARTITION BY lr.patient_uuid
	ORDER BY
	lr.date_result_reported DESC
	 ) as rowNum
	 from
	 public.laboratory_test lt
	 inner join laboratory_result lr on lr.test_id = lt.id
	 where
	 lab_test_id = 52 OR lab_test_id = 69 OR lab_test_id = 70
	 AND lr.date_result_reported IS NOT NULL
	 AND lr.date_result_reported <= :endDate
	 AND lr.date_result_reported >= '1901-01-01'
	 AND lr.result_reported is NOT NULL
	 AND lr.archived = 0
	 AND lr.facility_id = :facilityId
	) dt
	  where
	rowNum = 1),
	vaCauseOfDeath AS (
	SELECT
	 hst.hiv_status,
	 hst.person_id,
	 hst.cause_of_death,
	 hst.va_cause_of_death,
	 hst.status_date
	  FROM
	 (SELECT * FROM (SELECT DISTINCT (person_id) person_id, status_date, cause_of_death, va_cause_of_death,
	hiv_status, ROW_NUMBER() OVER (PARTITION BY person_id ORDER BY status_date DESC)
	 FROM hiv_status_tracker WHERE hiv_status ilike '%Died%' AND archived=0 AND status_date <= :endDate )s
	WHERE s.row_number=1) hst
	INNER JOIN hiv_enrollment_commencement he ON he.person_uuid = hst.person_id
	  WHERE hst.status_date <= :endDate
	),
	case_manager AS (
	 SELECT DISTINCT ON (cmp.person_uuid)person_uuid AS caseperson, cmp.case_manager_id, CONCAT(cm.first_name, ' ', cm.last_name) AS caseManager FROM (SELECT person_uuid, case_manager_id,
	 ROW_NUMBER () OVER (PARTITION BY person_uuid ORDER BY id DESC)
	 FROM case_manager_patients) cmp  INNER JOIN case_manager cm ON cm.id=cmp.case_manager_id
	 WHERE cmp.row_number=1 AND cm.facility_id=:facilityId),
	client_verification AS (
	 SELECT * FROM (select person_uuid, data->'attempt'->0->>'outcome' AS clientVerificationOutCome,
	data->'attempt'->0->>'verificationStatus' AS clientVerificationStatus,
	CAST (data->'attempt'->0->>'dateOfAttempt' AS DATE) AS dateOfOutcome,
	ROW_NUMBER() OVER ( PARTITION BY person_uuid ORDER BY CAST(data->'attempt'->0->>'dateOfAttempt' AS DATE) DESC)
	from public.hiv_observation where type = 'Client Verification'
	AND archived = 0 AND CAST(data->'attempt'->0->>'dateOfAttempt' AS DATE) <= :endDate AND CAST(data->'attempt'->0->>'dateOfAttempt' AS DATE) >= '1901-01-01' AND facility_id = :facilityId
	) clientVerification WHERE row_number = 1 AND dateOfOutcome IS NOT NULL )
SELECT DISTINCT ON (bd.personUuid) personUuid AS uniquePersonUuid,
    bd.*,
    CONCAT(bd.datimId, '_', bd.personUuid) AS ndrPatientIdentifier,
    p_lga.*,
    enroll.*,
    scd.*,
    cvlr.*,
    pdr.*,
    b.*,
    c.*,
    e.*,
    ca.dateOfCurrentRegimen,
    ca.person_uuid70,
    COALESCE(enroll.tpt_start_date, iptStart.dateOfIptStart) AS dateOfIptStart,
    COALESCE(enroll.tpt_completion_date, CAST(iptN.tptCompletionDate AS DATE), ipt.iptCompletionDate) AS iptCompletionDate,
    (CASE WHEN COALESCE(iptN.tptCompletionStatus, ipt.iptCompletionStatus) = 'IPT Completed' THEN 'Treatment completed' ELSE COALESCE(iptN.tptCompletionStatus, ipt.iptCompletionStatus) END) AS iptCompletionStatus,
    COALESCE(enroll.tpt_medication, iptStart.iptType) AS iptType, iptN.eligibilityTpt,
    cc.*,
    COALESCE(c.date_devolved, dsd1.dateOfDevolvement) dateOfDevolvement, COALESCE(c.dsd_status, dsd1.modelDevolvedTo) modelDevolvedTo,  dsd2.dateOfCurrentDSD, COALESCE(c.dsd_model, dsd2.currentDSDModel) currentDSDModel, dsd2.dateReturnToSite, dsd2.currentDsdOutlet, dsd2.dsdOutlet,
    (CASE WHEN COALESCE(tbTmentNew.tbTreatmentType, tbTment.tbTreatementType) IN ('New', 'Relapse', 'Relapsed') THEN 'New/Relapse' ELSE COALESCE(tbTmentNew.tbTreatmentType, tbTment.tbTreatementType) END)  AS tbTreatementType, tbTmentNew.cadScore,
    COALESCE(tbTmentNew.tbTreatmentStartDate, tbTment.tbTreatmentStartDate) AS tbTreatmentStartDate,
    COALESCE(tbTmentNew.treatmentOutcome, tbTment.tbTreatmentOutcome) AS tbTreatmentOutcome,
    COALESCE(tbTmentNew.completionDate, tbTment.tbCompletionDate) AS tbCompletionDate,
    COALESCE(tbTmentNew.person_uuid_tb, tbTment.tbTreatmentPersonUuid) AS tbTreatmentPersonUuid,
    (CASE WHEN (tbTmentNew.clinicallyEvaulated = 'Yes' AND tbTmentNew.tbScreeningType ILIKE '%Chest X-Ray with CAD and/or Symptom screening%' AND tbTmentNew.chestXrayDone = 'Yes' AND negativeTb.tbDiagnosticResult IS NOT NULL AND tbTmentNew.cadScore >= 40) THEN CAST(tbTmentNew.dateOfChestXrayResultTestDone AS DATE) ELSE NULL END)  AS dateTbScoreCad, (CASE WHEN (tbTmentNew.clinicallyEvaulated = 'Yes' AND tbTmentNew.tbScreeningType ILIKE '%Chest X-Ray with CAD and/or Symptom screening%' AND tbTmentNew.chestXrayDone = 'Yes' AND tbTmentNew.cadScore >= 40 AND negativeTb.tbDiagnosticResult IS NOT NULL) THEN tbTmentNew.chestXrayResultTest ELSE NULL END) AS resultTbScoreCad,
    tbSample.*,
    tbResult.*,
    tbS.*,
    tbl.*,
    crypt.*,
    CAST(NULLIF(REGEXP_REPLACE(cvlr.currentviralload, '[^0-9]', '', 'g'), '') AS INTEGER) AS clean_currentviralload,
    COALESCE (vaod.cause_of_death, ct.cause_of_death) AS causeOfDeath,
    COALESCE (vaod.va_cause_of_death, ct.va_cause_of_death) AS vaCauseOfDeath,
    (CASE WHEN prepre.status ILIKE '%DEATH%' THEN 'Died'
    WHEN prepre.status ILIKE '%out%' THEN 'Transferred Out'
    WHEN pre.status ILIKE '%DEATH%' THEN 'Died'
    WHEN pre.status ILIKE '%out%' THEN 'Transferred Out'
    WHEN (prepre.status ILIKE '%IIT%' OR prepre.status ILIKE '%stop%') AND (pre.status ILIKE '%ACTIVE%') THEN 'Active Restart'
    WHEN prepre.status ILIKE '%ACTIVE%' AND pre.status ILIKE '%ACTIVE%' THEN 'Active' ELSE REPLACE(pre.status, '_', ' ') END ) AS previousStatus,
    CAST((CASE WHEN prepre.status ILIKE '%DEATH%' THEN prepre.status_date
    WHEN prepre.status ILIKE '%out%' THEN prepre.status_date
    WHEN pre.status ILIKE '%DEATH%' THEN pre.status_date
    WHEN pre.status ILIKE '%out%' THEN pre.status_date
    WHEN (prepre.status ILIKE '%IIT%' OR prepre.status ILIKE '%stop%' ) AND (pre.status ILIKE '%ACTIVE%') THEN pre.status_date WHEN prepre.status ILIKE '%ACTIVE%' AND pre.status ILIKE '%ACTIVE%' THEN pre.status_date ELSE pre.status_date
    END ) AS DATE)AS previousStatusDate,
    (CASE WHEN ((pre.status ILIKE '%IIT%' OR pre.status ILIKE '%stop%') AND (ct.status ILIKE '%ACTIVE%')) THEN 'Active Restart'
    WHEN ct.status ILIKE '%ACTIVE%' THEN 'Active'
    WHEN ct.status ILIKE '%ART Transfer In%' THEN ''
    WHEN prepre.status ILIKE '%DEATH%' THEN 'Died'
    WHEN prepre.status ILIKE '%out%' THEN 'Transferred Out'
    WHEN pre.status ILIKE '%DEATH%' THEN 'Died'
    WHEN pre.status ILIKE '%out%' THEN 'Transferred Out'
    WHEN ct.status ILIKE '%IIT%' THEN 'IIT'
    WHEN ct.status ILIKE '%out%' THEN 'Transferred Out'
    WHEN ct.status ILIKE '%DEATH%' THEN 'Died'
    WHEN pre.status ILIKE '%ACTIVE%' AND ct.status ILIKE '%ACTIVE%' THEN 'Active'
    ELSE REPLACE(ct.status, '_', ' ') END ) AS currentStatus,
    CAST((CASE WHEN ct.status ILIKE '%ACTIVE%' THEN ct.status_date
    WHEN ct.status ILIKE '%ART Transfer In%' THEN ct.status_date
    WHEN prepre.status ILIKE '%DEATH%' THEN prepre.status_date
    WHEN prepre.status ILIKE '%out%' THEN prepre.status_date
    WHEN pre.status ILIKE '%DEATH%' THEN pre.status_date
    WHEN pre.status ILIKE '%out%' THEN pre.status_date
    WHEN ct.status ILIKE '%IIT%' THEN
    CASE WHEN (pre.status ILIKE '%DEATH%' OR pre.status ILIKE '%out%' OR pre.status ILIKE '%stop%') THEN pre.status_date ELSE ct.status_date END
    WHEN ct.status ILIKE '%stop%' THEN
    CASE
    WHEN (pre.status ILIKE '%DEATH%' OR pre.status ILIKE '%out%' OR pre.status ILIKE '%IIT%') THEN ct.status_date ELSE pre.status_date END
    WHEN ct.status ILIKE '%out%' THEN
    CASE WHEN (pre.status ILIKE '%DEATH%' OR pre.status ILIKE '%stop%' OR pre.status ILIKE '%IIT%') THEN pre.status_date
    ELSE ct.status_date END
    WHEN (pre.status ILIKE '%IIT%' OR pre.status ILIKE '%stop%') AND (ct.status ILIKE '%ACTIVE%') THEN ct.status_date
    WHEN pre.status ILIKE '%ACTIVE%' AND ct.status ILIKE '%ACTIVE%' THEN ct.status_date ELSE ct.status_date END )AS DATE) AS currentStatusDate,
    cvl.clientVerificationStatus, cvl.clientVerificationOutCome,
    (CASE WHEN prepre.status ILIKE '%DEATH%' THEN FALSE
    WHEN prepre.status ILIKE '%out%' THEN FALSE
    WHEN pre.status ILIKE '%DEATH%' THEN FALSE
    WHEN pre.status ILIKE '%out%' THEN FALSE
    WHEN ct.status ILIKE '%IIT%' THEN FALSE
    WHEN ct.status ILIKE '%out%' THEN FALSE
    WHEN ct.status ILIKE '%DEATH%' THEN FALSE
    WHEN ct.status ILIKE '%stop%' THEN FALSE
    WHEN (nvd.age >= 15 AND nvd.regimen ILIKE '%DTG%'
    AND enroll.artstartdate + 91 < :endDate AND ct.status ILIKE '%ACTIVE%' AND prepre.status ILIKE '%ACTIVE%' AND prepre.status ILIKE '%ACTIVE%') THEN TRUE
    WHEN (nvd.age >= 15 AND nvd.regimen NOT ILIKE '%DTG%'
    AND enroll.artstartdate + 181 < :endDate AND ct.status ILIKE '%ACTIVE%' AND prepre.status ILIKE '%ACTIVE%' AND prepre.status ILIKE '%ACTIVE%') THEN TRUE
    WHEN (nvd.age <= 15 AND enroll.artstartdate + 181 < :endDate AND ct.status ILIKE '%ACTIVE%' AND prepre.status ILIKE '%ACTIVE%' AND prepre.status ILIKE '%ACTIVE%') THEN TRUE
    WHEN CAST(NULLIF(REGEXP_REPLACE(cvlr.currentviralload, '[^0-9]', '', 'g'), '') AS INTEGER) IS NULL
    AND scd.dateofviralloadsamplecollection IS NULL AND
    cvlr.dateofcurrentviralload IS NULL
    AND CAST(enroll.artstartdate AS DATE) + 181 < :endDate AND ct.status ILIKE '%ACTIVE%' AND prepre.status ILIKE '%ACTIVE%' AND prepre.status ILIKE '%ACTIVE%' THEN TRUE
    WHEN CAST(NULLIF(REGEXP_REPLACE(cvlr.currentviralload, '[^0-9]', '', 'g'), '') AS INTEGER) IS NULL
    AND scd.dateofviralloadsamplecollection IS NOT NULL AND
    cvlr.dateofcurrentviralload IS NULL
    AND CAST(enroll.artstartdate AS DATE) + 91 < :endDate AND ct.status ILIKE '%ACTIVE%' AND prepre.status ILIKE '%ACTIVE%' AND prepre.status ILIKE '%ACTIVE%' THEN TRUE
    WHEN CAST(NULLIF(REGEXP_REPLACE(cvlr.currentviralload, '[^0-9]', '', 'g'), '') AS INTEGER) < 1000
    AND( scd.dateofviralloadsamplecollection < cvlr.dateofcurrentviralload
    OR  scd.dateofviralloadsamplecollection IS NULL )
    AND CAST(cvlr.dateofcurrentviralload AS DATE) + 181 < :endDate AND ct.status ILIKE '%ACTIVE%' AND prepre.status ILIKE '%ACTIVE%' AND prepre.status ILIKE '%ACTIVE%' THEN TRUE
    WHEN  CAST(NULLIF(REGEXP_REPLACE(cvlr.currentviralload, '[^0-9]', '', 'g'), '') AS INTEGER) < 1000
    AND (scd.dateofviralloadsamplecollection > cvlr.dateofcurrentviralload
    OR cvlr.dateofcurrentviralload IS NULL )
    AND CAST(scd.dateofviralloadsamplecollection AS DATE) + 91 < :endDate AND ct.status ILIKE '%ACTIVE%' AND prepre.status ILIKE '%ACTIVE%' AND prepre.status ILIKE '%ACTIVE%' THEN TRUE
    WHEN CAST(NULLIF(REGEXP_REPLACE(cvlr.currentviralload, '[^0-9]', '', 'g'), '') AS INTEGER) > 1000
    AND ( scd.dateofviralloadsamplecollection < cvlr.dateofcurrentviralload OR scd.dateofviralloadsamplecollection IS NULL)
    AND CAST(cvlr.dateofcurrentviralload AS DATE) + 91 < :endDate AND ct.status ILIKE '%ACTIVE%' AND prepre.status ILIKE '%ACTIVE%' AND prepre.status ILIKE '%ACTIVE%' THEN TRUE
    WHEN CAST(NULLIF(REGEXP_REPLACE(cvlr.currentviralload, '[^0-9]', '', 'g'), '') AS INTEGER) > 1000 AND (scd.dateofviralloadsamplecollection > cvlr.dateofcurrentviralload OR cvlr.dateofcurrentviralload IS NULL)
    AND CAST(scd.dateofviralloadsamplecollection AS DATE) + 91 < :endDate AND ct.status ILIKE '%ACTIVE%' AND prepre.status ILIKE '%ACTIVE%' AND prepre.status ILIKE '%ACTIVE%' THEN TRUE
    ELSE FALSE END ) AS vlEligibilityStatus,
    CAST(NULLIF(REGEXP_REPLACE(cvlr.currentviralload, '[^0-9]', '', 'g'), '') AS INTEGER) AS test,
    (CASE WHEN prepre.status ILIKE '%DEATH%' THEN NULL
    WHEN prepre.status ILIKE '%out%' THEN NULL
    WHEN pre.status ILIKE '%DEATH%' THEN NULL
    WHEN pre.status ILIKE '%out%' THEN NULL
    WHEN ct.status ILIKE '%IIT%' THEN NULL
    WHEN ct.status ILIKE '%out%' THEN NULL
    WHEN ct.status ILIKE '%DEATH%' THEN NULL
    WHEN ct.status ILIKE '%stop%' THEN NULL
    WHEN (nvd.age >= 15
    AND nvd.regimen ILIKE '%DTG%'
    AND enroll.artstartdate + 91 < :endDate AND ct.status ILIKE '%ACTIVE%' AND prepre.status ILIKE '%ACTIVE%' AND prepre.status ILIKE '%ACTIVE%')
    THEN CAST(enroll.artstartdate + 91 AS DATE)
    WHEN (nvd.age >= 15
    AND nvd.regimen NOT ILIKE '%DTG%'
    AND enroll.artstartdate + 181 < :endDate AND ct.status ILIKE '%ACTIVE%' AND prepre.status ILIKE '%ACTIVE%' AND prepre.status ILIKE '%ACTIVE%')
    THEN CAST(enroll.artstartdate + 181 AS DATE)
    WHEN (nvd.age <= 15 AND enroll.artstartdate + 181 < :endDate AND ct.status ILIKE '%ACTIVE%' AND prepre.status ILIKE '%ACTIVE%' AND prepre.status ILIKE '%ACTIVE%')
    THEN CAST(enroll.artstartdate + 181 AS DATE)
    WHEN CAST(NULLIF(REGEXP_REPLACE(cvlr.currentviralload, '[^0-9]', '', 'g'), '') AS INTEGER) IS NULL
    AND scd.dateofviralloadsamplecollection IS NULL AND
    cvlr.dateofcurrentviralload IS NULL
    AND CAST(enroll.artstartdate AS DATE) + 181 < :endDate AND ct.status ILIKE '%ACTIVE%' AND prepre.status ILIKE '%ACTIVE%' AND prepre.status ILIKE '%ACTIVE%' THEN
    CAST(enroll.artstartdate AS DATE) + 181
    WHEN CAST(NULLIF(REGEXP_REPLACE(cvlr.currentviralload, '[^0-9]', '', 'g'), '') AS INTEGER) IS NULL
    AND scd.dateofviralloadsamplecollection IS NOT NULL AND
    cvlr.dateofcurrentviralload IS NULL
    AND CAST(enroll.artstartdate AS DATE) + 91 < :endDate AND ct.status ILIKE '%ACTIVE%' AND prepre.status ILIKE '%ACTIVE%' AND prepre.status ILIKE '%ACTIVE%' THEN
    CAST(enroll.artstartdate AS DATE) + 91
    WHEN CAST(NULLIF(REGEXP_REPLACE(cvlr.currentviralload, '[^0-9]', '', 'g'), '') AS INTEGER) < 1000
    AND( scd.dateofviralloadsamplecollection < cvlr.dateofcurrentviralload
    OR  scd.dateofviralloadsamplecollection IS NULL )
    AND CAST(cvlr.dateofcurrentviralload AS DATE) + 181 < :endDate AND ct.status ILIKE '%ACTIVE%' AND prepre.status ILIKE '%ACTIVE%' AND prepre.status ILIKE '%ACTIVE%'
    THEN CAST(cvlr.dateofcurrentviralload AS DATE) + 181
    WHEN  CAST(NULLIF(REGEXP_REPLACE(cvlr.currentviralload, '[^0-9]', '', 'g'), '') AS INTEGER) < 1000
    AND (scd.dateofviralloadsamplecollection > cvlr.dateofcurrentviralload
    OR cvlr.dateofcurrentviralload IS NULL)
    AND CAST(scd.dateofviralloadsamplecollection AS DATE) + 91 < :endDate AND ct.status ILIKE '%ACTIVE%' AND prepre.status ILIKE '%ACTIVE%' AND prepre.status ILIKE '%ACTIVE%' THEN
    CAST(scd.dateofviralloadsamplecollection AS DATE) + 91
    WHEN CAST(NULLIF(REGEXP_REPLACE(cvlr.currentviralload, '[^0-9]', '', 'g'), '') AS INTEGER) > 1000
    AND ( scd.dateofviralloadsamplecollection < cvlr.dateofcurrentviralload OR scd.dateofviralloadsamplecollection IS NULL)
    AND CAST(cvlr.dateofcurrentviralload AS DATE) + 91 < :endDate AND ct.status ILIKE '%ACTIVE%' AND prepre.status ILIKE '%ACTIVE%' AND prepre.status ILIKE '%ACTIVE%' THEN
    CAST(cvlr.dateofcurrentviralload AS DATE) + 91
    WHEN CAST(NULLIF(REGEXP_REPLACE(cvlr.currentviralload, '[^0-9]', '', 'g'), '') AS INTEGER) > 1000 AND (scd.dateofviralloadsamplecollection > cvlr.dateofcurrentviralload OR cvlr.dateofcurrentviralload IS NULL)
    AND CAST(scd.dateofviralloadsamplecollection AS DATE) + 91 < :endDate AND ct.status ILIKE '%ACTIVE%' AND prepre.status ILIKE '%ACTIVE%' AND prepre.status ILIKE '%ACTIVE%' THEN
    CAST(scd.dateofviralloadsamplecollection AS DATE) + 91 ELSE NULL END) AS dateOfVlEligibilityStatus,
    (CASE WHEN cd.cd4lb IS NOT NULL THEN  cd.cd4lb
    WHEN  enroll.cd_4 IS NOT NULL THEN CAST(enroll.cd_4 as VARCHAR)
    ELSE NULL END) as lastCd4Count,
    (CASE WHEN cd.dateOfCd4Lb IS NOT NULL AND cd.cd4lb IS NOT NULL THEN  CAST(cd.dateOfCd4Lb as DATE)
    WHEN enroll.artStartDate IS NOT NULL AND enroll.cd_4 IS NOT NULL THEN CAST(enroll.artStartDate as DATE)
    ELSE NULL END) as dateOfLastCd4Count,
    INITCAP(cm.caseManager) AS caseManager,
    -- Peter Start
    tbTmentNew.specimenSentDate,
    CASE WHEN posTb.personTbResult IS NOT NULL THEN TRUE ELSE FALSE END AS hasActiveTb,
	CASE WHEN posTb.personTbResult IS NOT NULL THEN posTb.dateofTbDiagnosticResultReceived ELSE posTb.dateofTbDiagnosticResultReceived END AS dateOfTbPositiveResult,
	tbTmentNew.tbTreatmentStartDate AS tbTreatmentStartDateRaw,
	iptN.tptCompletionStatus AS tptCompletionStatusRaw,
	CAST(iptN.tptCompletionDate AS DATE) AS tptCompletionDateRaw,
	pharmIpt.pharm_tpt_initiation_date AS pharmacyTptStartDateRaw,
	pharmIpt.pharm_tpt_any_refill_date AS pharmacyTptEverReceivedDateRaw,
	-- Expose multi-drug variables:
	pharmIpt.pharm_6h_start_date,
	pharmIpt.pharm_6h_any_date,
	pharmIpt.pharm_3hp_start_date,
	pharmIpt.pharm_3hp_any_date,
	pharmIpt.pharm_3rh_start_date,
	pharmIpt.pharm_3rh_any_date
	-- Peter End
	FROM bio_data bd
	INNER JOIN hivEnrollment enroll ON enroll.personUuid101 = bd.personUuid
	 LEFT JOIN patient_lga p_lga on p_lga.personUuid11 = bd.personUuid
	 LEFT JOIN pharmacy_details_regimen pdr ON pdr.person_uuid40 = bd.personUuid
	 LEFT JOIN current_clinical c ON c.person_uuid10 = bd.personUuid
	 LEFT JOIN sample_collection_date scd ON scd.person_uuid120 = bd.personUuid
	 LEFT JOIN current_vl_result  cvlr ON cvlr.person_uuid130 = bd.personUuid
	 LEFT JOIN  labCD4 cd on cd.cd4_person_uuid = bd.personUuid
	 LEFT JOIN eac e ON e.person_uuid50 = bd.personUuid
	 LEFT JOIN biometric b ON b.person_uuid60 = bd.personUuid
	 LEFT JOIN current_regimen  ca ON ca.person_uuid70 = bd.personUuid
	 LEFT JOIN ipt ipt ON ipt.personUuid80 = bd.personUuid
	 LEFT JOIN iptNew iptN ON iptN.person_uuid = bd.personUuid
	 LEFT JOIN cervical_cancer cc ON cc.person_uuid90 = bd.personUuid
	 LEFT JOIN current_status ct ON ct.cuPersonUuid = bd.personUuid
	 LEFT JOIN previous pre ON pre.prePersonUuid = ct.cuPersonUuid
	 LEFT JOIN previous_previous prepre ON prepre.prePrePersonUuid = ct.cuPersonUuid
	 LEFT JOIN naive_vl_data nvd ON nvd.nvl_person_uuid = bd.personUuid
	 LEFT JOIN tb_sample_collection tbSample ON tbSample.personTbSample = bd.personUuid
	 LEFT JOIN  tbTreatment tbTment ON tbTment.tbTreatmentPersonUuid = bd.personUuid
	 LEFT JOIN  tbTreatmentNew tbTmentNew ON tbTmentNew.person_uuid_tb = bd.personUuid
	 LEFT JOIN  current_tb_result tbResult ON tbResult.personTbResult = bd.personUuid
	 LEFT JOIN crytococal_antigen crypt on crypt.personuuid12= bd.personUuid
	 LEFT JOIN  tbstatus tbS on tbS.person_uuid = bd.personUuid
	 LEFT JOIN  tblam tbl  on tbl.personuuidtblam = bd.personUuid
	 LEFT JOIN  dsd1 dsd1  on dsd1.person_uuid_dsd_1 = bd.personUuid
	 LEFT JOIN  dsd2 dsd2  on dsd2.person_uuid_dsd_2 = bd.personUuid
	 LEFT JOIN case_manager cm on cm.caseperson= bd.personUuid
	 LEFT JOIN client_verification cvl on cvl.person_uuid = bd.personUuid
	 LEFT JOIN vaCauseOfDeath vaod ON vaod.person_id = bd.personUuid
	 LEFT JOIN negativeTbDiagnosticResults negativeTb ON negativeTb.personTbResult = bd.personUuid AND negativeTb.dateOfTbSampleCollected = tbTmentNew.specimenSentDate
	 LEFT JOIN ipt_s iptStart ON iptStart.person_uuid = bd.personUuid
	 -- Peter Start
	 LEFT JOIN positiveTbDiagnosticResults posTb ON posTb.personTbResult = bd.personUuid
	 LEFT JOIN pharmacy_tpt_data pharmIpt ON pharmIpt.pharm_person_uuid = bd.personUuid
	 -- Peter End
 ),
art1_src AS (
SELECT
        gender,
        uniquepersonuuid,
        is_kp,
        kp_typology_id,
        CASE
            WHEN age_group = '<1' THEN '<1'
            WHEN age_group = '1-4' THEN '1-4'
            WHEN age_group = '5-9' THEN '5-9'
            WHEN age_group = '10-14' THEN '10-14'
            WHEN age_group = '15-19' THEN '15-19'
            WHEN age_group = '20-24' THEN '20-24'
            WHEN age_group IN ('25-29','30-34','35-39','40-44','45-49')
                THEN '25-49'
            WHEN age_group = '50+'
                THEN '50+'
        END AS ageGroup
    FROM all_records
    WHERE artstartdate BETWEEN :startDate AND :endDate
      AND LOWER(careentry) <> 'transfer-in'
),

art1_wide AS (
    SELECT
        gender AS rowLabel,

        COUNT(DISTINCT uniquepersonuuid)
            FILTER (WHERE ageGroup = '<1') AS lt1,

        COUNT(DISTINCT uniquepersonuuid)
            FILTER (WHERE ageGroup = '1-4') AS age_14,

        COUNT(DISTINCT uniquepersonuuid)
            FILTER (WHERE ageGroup = '5-9') AS age_59,

        COUNT(DISTINCT uniquepersonuuid)
            FILTER (WHERE ageGroup = '10-14') AS age_1014,

        COUNT(DISTINCT uniquepersonuuid)
            FILTER (WHERE ageGroup = '15-19') AS age_1519,

        COUNT(DISTINCT uniquepersonuuid)
            FILTER (WHERE ageGroup = '20-24') AS age_2024,

        COUNT(DISTINCT uniquepersonuuid)
            FILTER (WHERE ageGroup = '25-49') AS age_2549,

        COUNT(DISTINCT uniquepersonuuid)
            FILTER (WHERE ageGroup = '50+') AS age_50plus,

        COUNT(DISTINCT uniquepersonuuid) AS total

    FROM art1_src
    WHERE gender IN ('Male','Female')
    GROUP BY gender
),

section_art1 AS (
    SELECT
        'ART_1' AS section,
        w.rowLabel,

        CASE
            WHEN w.rowLabel = 'Male' THEN 1
            WHEN w.rowLabel = 'Female' THEN 2
        END AS row_ord,

        kv.ord,
        kv.columnKey,
        kv.value

    FROM art1_wide w
    CROSS JOIN LATERAL (
        VALUES
            (1,  CASE WHEN w.rowLabel='Male' THEN 'male_lt1'    ELSE 'female_lt1'    END, COALESCE(w.lt1,0)),
            (2,  CASE WHEN w.rowLabel='Male' THEN 'male_14'     ELSE 'female_14'     END, COALESCE(w.age_14,0)),
            (3,  CASE WHEN w.rowLabel='Male' THEN 'male_59'     ELSE 'female_59'     END, COALESCE(w.age_59,0)),
            (4,  CASE WHEN w.rowLabel='Male' THEN 'male_1014'   ELSE 'female_1014'   END, COALESCE(w.age_1014,0)),
            (5,  CASE WHEN w.rowLabel='Male' THEN 'male_1519'   ELSE 'female_1519'   END, COALESCE(w.age_1519,0)),
            (6,  CASE WHEN w.rowLabel='Male' THEN 'male_2024'   ELSE 'female_2024'   END, COALESCE(w.age_2024,0)),
            (7,  CASE WHEN w.rowLabel='Male' THEN 'male_2549'   ELSE 'female_2549'   END, COALESCE(w.age_2549,0)),
            (8,  CASE WHEN w.rowLabel='Male' THEN 'male_50plus' ELSE 'female_50plus' END, COALESCE(w.age_50plus,0)),
            (9,  CASE WHEN w.rowLabel='Male' THEN 'total_male'  ELSE 'total_female'  END, COALESCE(w.total,0))
    ) kv(ord,columnKey,value)
),

art1_kp_wide AS (
    SELECT
        COUNT(DISTINCT uniquepersonuuid)
            FILTER (
                WHERE is_kp = TRUE
                AND kp_typology_id = 'KP_TYPE_MSM'
            ) AS msm,

        COUNT(DISTINCT uniquepersonuuid)
            FILTER (
                WHERE is_kp = TRUE
                AND kp_typology_id = 'KP_TYPE_FSW'
            ) AS fsw,

        COUNT(DISTINCT uniquepersonuuid)
            FILTER (
                WHERE is_kp = TRUE
                AND kp_typology_id = 'KP_TYPE_PWID'
            ) AS pwid,

        COUNT(DISTINCT uniquepersonuuid)
            FILTER (
                WHERE is_kp = TRUE
                AND kp_typology_id = 'KP_TYPE_TG'
            ) AS tg,

        COUNT(DISTINCT uniquepersonuuid)
            FILTER (
                WHERE is_kp = TRUE
                AND kp_typology_id = 'KP_TYPE_PERSONS_IN_CUSTODIAL_CENTERS'
            ) AS picc,

        COUNT(DISTINCT uniquepersonuuid)
            FILTER (
                WHERE is_kp = TRUE
            ) AS total

    FROM art1_src
),

section_art1_kp AS (
    SELECT
        'ART_1' AS section,
        'KP Typology' AS rowLabel,
        3 AS row_ord,

        kv.ord,
        kv.columnKey,
        kv.value

    FROM art1_kp_wide w
    CROSS JOIN LATERAL (
        VALUES
            (1, 'total_kp_msm',  COALESCE(w.msm,0)),
            (2, 'total_kp_fsw',  COALESCE(w.fsw,0)),
            (3, 'total_kp_pwid', COALESCE(w.pwid,0)),
            (4, 'total_kp_tg',   COALESCE(w.tg,0)),
            (5, 'total_kp_picc', COALESCE(w.picc,0)),
            (6, 'total_kp',      COALESCE(w.total,0))
    ) kv(ord,columnKey,value)
),

art2_1st_line_src AS (
    SELECT
        gender,
        uniquepersonuuid,
        is_kp,
        kp_typology_id,
        CASE
            WHEN age_group = '<1' THEN '<1'
            WHEN age_group = '1-4' THEN '1-4'
            WHEN age_group = '5-9' THEN '5-9'
            WHEN age_group = '10-14' THEN '10-14'
            WHEN age_group = '15-19' THEN '15-19'
            WHEN age_group = '20-24' THEN '20-24'
            WHEN age_group IN ('25-29','30-34','35-39','40-44','45-49')
                THEN '25-49'
            WHEN age_group = '50+'
                THEN '50+'
        END AS ageGroup
    FROM all_records
    WHERE currentstatus = 'Active'
      AND currentregimenline ILIKE '%1st line'
),

art2_1st_line_wide AS (
    SELECT
        gender AS rowLabel,

        COUNT(DISTINCT uniquepersonuuid)
            FILTER (WHERE ageGroup = '<1') AS lt1,

        COUNT(DISTINCT uniquepersonuuid)
            FILTER (WHERE ageGroup = '1-4') AS age_14,

        COUNT(DISTINCT uniquepersonuuid)
            FILTER (WHERE ageGroup = '5-9') AS age_59,

        COUNT(DISTINCT uniquepersonuuid)
            FILTER (WHERE ageGroup = '10-14') AS age_1014,

        COUNT(DISTINCT uniquepersonuuid)
            FILTER (WHERE ageGroup = '15-19') AS age_1519,

        COUNT(DISTINCT uniquepersonuuid)
            FILTER (WHERE ageGroup = '20-24') AS age_2024,

        COUNT(DISTINCT uniquepersonuuid)
            FILTER (WHERE ageGroup = '25-49') AS age_2549,

        COUNT(DISTINCT uniquepersonuuid)
            FILTER (WHERE ageGroup = '50+') AS age_50plus,

        COUNT(DISTINCT uniquepersonuuid) AS total

    FROM art2_1st_line_src
    WHERE gender IN ('Male','Female')
    GROUP BY gender
),

section_art2_1st_line AS (
    SELECT
        'ART_2' AS section,
        w.rowLabel,

        CASE
            WHEN w.rowLabel = 'Male' THEN 1
            WHEN w.rowLabel = 'Female' THEN 2
        END AS row_ord,

        kv.ord,
        kv.columnKey,
        kv.value

    FROM art2_1st_line_wide w
    CROSS JOIN LATERAL (
        VALUES
            (1, CASE WHEN w.rowLabel='Male' THEN 'male_lt1'    ELSE 'female_lt1' END, COALESCE(w.lt1,0)),
            (2, CASE WHEN w.rowLabel='Male' THEN 'male_14'     ELSE 'female_14' END, COALESCE(w.age_14,0)),
            (3, CASE WHEN w.rowLabel='Male' THEN 'male_59'     ELSE 'female_59' END, COALESCE(w.age_59,0)),
            (4, CASE WHEN w.rowLabel='Male' THEN 'male_1014'   ELSE 'female_1014' END, COALESCE(w.age_1014,0)),
            (5, CASE WHEN w.rowLabel='Male' THEN 'male_1519'   ELSE 'female_1519' END, COALESCE(w.age_1519,0)),
            (6, CASE WHEN w.rowLabel='Male' THEN 'male_2024'   ELSE 'female_2024' END, COALESCE(w.age_2024,0)),
            (7, CASE WHEN w.rowLabel='Male' THEN 'male_2549'   ELSE 'female_2549' END, COALESCE(w.age_2549,0)),
            (8, CASE WHEN w.rowLabel='Male' THEN 'male_50plus' ELSE 'female_50plus' END, COALESCE(w.age_50plus,0)),
            (9, CASE WHEN w.rowLabel='Male' THEN 'total_male'  ELSE 'total_female' END, COALESCE(w.total,0))
    ) kv(ord,columnKey,value)
),

----------------
art2_2nd_line_src AS (
    SELECT
        gender,
        uniquepersonuuid,
        is_kp,
        kp_typology_id,
        CASE
            WHEN age_group = '<1' THEN '<1'
            WHEN age_group = '1-4' THEN '1-4'
            WHEN age_group = '5-9' THEN '5-9'
            WHEN age_group = '10-14' THEN '10-14'
            WHEN age_group = '15-19' THEN '15-19'
            WHEN age_group = '20-24' THEN '20-24'
            WHEN age_group IN ('25-29','30-34','35-39','40-44','45-49')
                THEN '25-49'
            WHEN age_group = '50+'
                THEN '50+'
        END AS ageGroup
    FROM all_records
    WHERE currentstatus = 'Active'
      AND currentregimenline ILIKE '%2nd line'
),

art2_2nd_line_wide AS (
    SELECT
        gender AS rowLabel,

        COUNT(DISTINCT uniquepersonuuid)
            FILTER (WHERE ageGroup = '<1') AS lt1,

        COUNT(DISTINCT uniquepersonuuid)
            FILTER (WHERE ageGroup = '1-4') AS age_14,

        COUNT(DISTINCT uniquepersonuuid)
            FILTER (WHERE ageGroup = '5-9') AS age_59,

        COUNT(DISTINCT uniquepersonuuid)
            FILTER (WHERE ageGroup = '10-14') AS age_1014,

        COUNT(DISTINCT uniquepersonuuid)
            FILTER (WHERE ageGroup = '15-19') AS age_1519,

        COUNT(DISTINCT uniquepersonuuid)
            FILTER (WHERE ageGroup = '20-24') AS age_2024,

        COUNT(DISTINCT uniquepersonuuid)
            FILTER (WHERE ageGroup = '25-49') AS age_2549,

        COUNT(DISTINCT uniquepersonuuid)
            FILTER (WHERE ageGroup = '50+') AS age_50plus,

        COUNT(DISTINCT uniquepersonuuid) AS total

    FROM art2_2nd_line_src
    WHERE gender IN ('Male','Female')
    GROUP BY gender
),

section_art2_2nd_line AS (
    SELECT
        'ART_2' AS section,
        w.rowLabel,

        CASE
            WHEN w.rowLabel = 'Male' THEN 1
            WHEN w.rowLabel = 'Female' THEN 2
        END AS row_ord,

        kv.ord,
        kv.columnKey,
        kv.value

    FROM art2_2nd_line_wide w
    CROSS JOIN LATERAL (
        VALUES
            (1, CASE WHEN w.rowLabel='Male' THEN '2male_lt1'    ELSE '2female_lt1' END, COALESCE(w.lt1,0)),
            (2, CASE WHEN w.rowLabel='Male' THEN '2male_14'     ELSE '2female_14' END, COALESCE(w.age_14,0)),
            (3, CASE WHEN w.rowLabel='Male' THEN '2male_59'     ELSE '2female_59' END, COALESCE(w.age_59,0)),
            (4, CASE WHEN w.rowLabel='Male' THEN '2male_1014'   ELSE '2female_1014' END, COALESCE(w.age_1014,0)),
            (5, CASE WHEN w.rowLabel='Male' THEN '2male_1519'   ELSE '2female_1519' END, COALESCE(w.age_1519,0)),
            (6, CASE WHEN w.rowLabel='Male' THEN '2male_2024'   ELSE '2female_2024' END, COALESCE(w.age_2024,0)),
            (7, CASE WHEN w.rowLabel='Male' THEN '2male_2549'   ELSE '2female_2549' END, COALESCE(w.age_2549,0)),
            (8, CASE WHEN w.rowLabel='Male' THEN '2male_50plus' ELSE '2female_50plus' END, COALESCE(w.age_50plus,0)),
            (9, CASE WHEN w.rowLabel='Male' THEN '2total_male'  ELSE '2total_female' END, COALESCE(w.total,0))
    ) kv(ord,columnKey,value)
),

art2_3rd_line_src AS (
    SELECT
        gender,
        uniquepersonuuid,
        is_kp,
        kp_typology_id,
        CASE
            WHEN age_group = '<1' THEN '<1'
            WHEN age_group = '1-4' THEN '1-4'
            WHEN age_group = '5-9' THEN '5-9'
            WHEN age_group = '10-14' THEN '10-14'
            WHEN age_group = '15-19' THEN '15-19'
            WHEN age_group = '20-24' THEN '20-24'
            WHEN age_group IN ('25-29','30-34','35-39','40-44','45-49')
                THEN '25-49'
            WHEN age_group = '50+'
                THEN '50+'
        END AS ageGroup
    FROM all_records
    WHERE currentstatus = 'Active'
      AND currentregimenline ILIKE '%3rd line'
),

art2_3rd_line_wide AS (
    SELECT
        gender AS rowLabel,

        COUNT(DISTINCT uniquepersonuuid)
            FILTER (WHERE ageGroup = '<1') AS lt1,

        COUNT(DISTINCT uniquepersonuuid)
            FILTER (WHERE ageGroup = '1-4') AS age_14,

        COUNT(DISTINCT uniquepersonuuid)
            FILTER (WHERE ageGroup = '5-9') AS age_59,

        COUNT(DISTINCT uniquepersonuuid)
            FILTER (WHERE ageGroup = '10-14') AS age_1014,

        COUNT(DISTINCT uniquepersonuuid)
            FILTER (WHERE ageGroup = '15-19') AS age_1519,

        COUNT(DISTINCT uniquepersonuuid)
            FILTER (WHERE ageGroup = '20-24') AS age_2024,

        COUNT(DISTINCT uniquepersonuuid)
            FILTER (WHERE ageGroup = '25-49') AS age_2549,

        COUNT(DISTINCT uniquepersonuuid)
            FILTER (WHERE ageGroup = '50+') AS age_50plus,

        COUNT(DISTINCT uniquepersonuuid) AS total

    FROM art2_3rd_line_src
    WHERE gender IN ('Male','Female')
    GROUP BY gender
),

section_art2_3rd_line AS (
    SELECT
        'ART_2' AS section,
        w.rowLabel,

        CASE
            WHEN w.rowLabel = 'Male' THEN 1
            WHEN w.rowLabel = 'Female' THEN 2
        END AS row_ord,

        kv.ord,
        kv.columnKey,
        kv.value

    FROM art2_3rd_line_wide w
    CROSS JOIN LATERAL (
        VALUES
            (1, CASE WHEN w.rowLabel='Male' THEN '3male_lt1'    ELSE '3female_lt1' END, COALESCE(w.lt1,0)),
            (2, CASE WHEN w.rowLabel='Male' THEN '3male_14'     ELSE '3female_14' END, COALESCE(w.age_14,0)),
            (3, CASE WHEN w.rowLabel='Male' THEN '3male_59'     ELSE '3female_59' END, COALESCE(w.age_59,0)),
            (4, CASE WHEN w.rowLabel='Male' THEN '3male_1014'   ELSE '3female_1014' END, COALESCE(w.age_1014,0)),
            (5, CASE WHEN w.rowLabel='Male' THEN '3male_1519'   ELSE '3female_1519' END, COALESCE(w.age_1519,0)),
            (6, CASE WHEN w.rowLabel='Male' THEN '3male_2024'   ELSE '3female_2024' END, COALESCE(w.age_2024,0)),
            (7, CASE WHEN w.rowLabel='Male' THEN '3male_2549'   ELSE '3female_2549' END, COALESCE(w.age_2549,0)),
            (8, CASE WHEN w.rowLabel='Male' THEN '3male_50plus' ELSE '3female_50plus' END, COALESCE(w.age_50plus,0)),
            (9, CASE WHEN w.rowLabel='Male' THEN '3total_male'  ELSE '3total_female' END, COALESCE(w.total,0))
    ) kv(ord,columnKey,value)
),
art2_kp_wide AS (
    SELECT
        COUNT(DISTINCT uniquepersonuuid)
            FILTER (
                WHERE currentstatus = 'Active'
                  AND is_kp = TRUE
                  AND kp_typology_id = 'KP_TYPE_MSM'
            ) AS msm,

        COUNT(DISTINCT uniquepersonuuid)
            FILTER (
                WHERE currentstatus = 'Active'
                  AND is_kp = TRUE
                  AND kp_typology_id = 'KP_TYPE_FSW'
            ) AS fsw,

        COUNT(DISTINCT uniquepersonuuid)
            FILTER (
                WHERE currentstatus = 'Active'
                  AND is_kp = TRUE
                  AND kp_typology_id = 'KP_TYPE_PWID'
            ) AS pwid,

        COUNT(DISTINCT uniquepersonuuid)
            FILTER (
                WHERE currentstatus = 'Active'
                  AND is_kp = TRUE
                  AND kp_typology_id = 'KP_TYPE_TG'
            ) AS tg,

        COUNT(DISTINCT uniquepersonuuid)
            FILTER (
                WHERE currentstatus = 'Active'
                  AND is_kp = TRUE
                  AND kp_typology_id =
                      'KP_TYPE_PERSONS_IN_CUSTODIAL_CENTERS'
            ) AS picc,

        COUNT(DISTINCT uniquepersonuuid)
            FILTER (
                WHERE currentstatus = 'Active'
                  AND is_kp = TRUE
            ) AS total
    FROM all_records
),

section_art2_kp AS (
    SELECT
        'ART_2' AS section,
        'KP Typology' AS rowLabel,
        3 AS row_ord,

        kv.ord,
        kv.columnKey,
        kv.value

    FROM art2_kp_wide w
    CROSS JOIN LATERAL (
        VALUES
            (1, 'total_kp_msm',  COALESCE(w.msm,0)),
            (2, 'total_kp_fsw',  COALESCE(w.fsw,0)),
            (3, 'total_kp_pwid', COALESCE(w.pwid,0)),
            (4, 'total_kp_tg',   COALESCE(w.tg,0)),
            (5, 'total_kp_picc', COALESCE(w.picc,0)),
            (6, 'total_kp',      COALESCE(w.total,0))
    ) kv(ord,columnKey,value)
),

art2_mmd_wide AS (
    SELECT
        COUNT(DISTINCT uniquepersonuuid)
            FILTER (
                WHERE currentstatus = 'Active'
                  AND monthsofarvrefill::numeric < 3
            ) AS total_mmdlt3,

        COUNT(DISTINCT uniquepersonuuid)
            FILTER (
                WHERE currentstatus = 'Active'
                  AND monthsofarvrefill::numeric BETWEEN 3 AND 5
            ) AS total_mmd35,

        COUNT(DISTINCT uniquepersonuuid)
            FILTER (
                WHERE currentstatus = 'Active'
                  AND monthsofarvrefill::numeric >= 6
            ) AS total_mmd6plus,

        COUNT(DISTINCT uniquepersonuuid)
            FILTER (
                WHERE currentstatus = 'Active'
                  AND monthsofarvrefill > 0
            ) AS total
    FROM all_records
),

section_art2_mmd AS (
    SELECT
        'ART_2' AS section,
        'Multi-Month Dispensing' AS rowLabel,
        4 AS row_ord,

        kv.ord,
        kv.columnKey,
        kv.value

    FROM art2_mmd_wide w
    CROSS JOIN LATERAL (
        VALUES
            (1, 'total_mmdlt3',  COALESCE(w.total_mmdlt3,0)),
            (2, 'total_mmd35',   COALESCE(w.total_mmd35,0)),
            (3, 'total_mmd6plus',COALESCE(w.total_mmd6plus,0)),
            (4, 'total',         COALESCE(w.total,0))
    ) kv(ord,columnKey,value)
),
art3_src AS (
    SELECT
        gender,
        uniquepersonuuid,
        is_kp,
        kp_typology_id,
		currentviralload,
        CASE
            WHEN age_group = '<1' THEN '<1'
            WHEN age_group = '1-4' THEN '1-4'
            WHEN age_group = '5-9' THEN '5-9'
            WHEN age_group = '10-14' THEN '10-14'
            WHEN age_group = '15-19' THEN '15-19'
            WHEN age_group = '20-24' THEN '20-24'
            WHEN age_group IN ('25-29','30-34','35-39','40-44','45-49')
                THEN '25-49'
            WHEN age_group = '50+'
                THEN '50+'
        END AS ageGroup
    FROM all_records
    WHERE currentstatus = 'Active'
      AND (
            EXTRACT(YEAR FROM AGE(:endDate, artstartdate)) * 12 +
            EXTRACT(MONTH FROM AGE(:endDate, artstartdate))
          ) >= 6
      AND currentviralload IS NOT NULL
      AND currentviralload <> 'Failed'
      AND (
            EXTRACT(YEAR FROM AGE(:endDate, dateofcurrentviralload)) * 12 +
            EXTRACT(MONTH FROM AGE(:endDate, dateofcurrentviralload))
          ) < 12
),
art3_wide AS (
    SELECT
        gender AS rowLabel,

        COUNT(DISTINCT uniquepersonuuid)
            FILTER (WHERE ageGroup = '<1') AS lt1,

        COUNT(DISTINCT uniquepersonuuid)
            FILTER (WHERE ageGroup = '1-4') AS age_14,

        COUNT(DISTINCT uniquepersonuuid)
            FILTER (WHERE ageGroup = '5-9') AS age_59,

        COUNT(DISTINCT uniquepersonuuid)
            FILTER (WHERE ageGroup = '10-14') AS age_1014,

        COUNT(DISTINCT uniquepersonuuid)
            FILTER (WHERE ageGroup = '15-19') AS age_1519,

        COUNT(DISTINCT uniquepersonuuid)
            FILTER (WHERE ageGroup = '20-24') AS age_2024,

        COUNT(DISTINCT uniquepersonuuid)
            FILTER (WHERE ageGroup = '25-49') AS age_2549,

        COUNT(DISTINCT uniquepersonuuid)
            FILTER (WHERE ageGroup = '50+') AS age_50plus,

        COUNT(DISTINCT uniquepersonuuid) AS total

    FROM art3_src
    WHERE gender IN ('Male','Female')
    GROUP BY gender
),

section_art3 AS (
    SELECT
        'ART_3' AS section,
        w.rowLabel,

        CASE
            WHEN w.rowLabel = 'Male' THEN 1
            WHEN w.rowLabel = 'Female' THEN 2
        END AS row_ord,

        kv.ord,
        kv.columnKey,
        kv.value

    FROM art3_wide w
    CROSS JOIN LATERAL (
        VALUES
            (1, CASE WHEN w.rowLabel='Male' THEN 'male_lt1' ELSE 'female_lt1' END, COALESCE(w.lt1,0)),
            (2, CASE WHEN w.rowLabel='Male' THEN 'male_14' ELSE 'female_14' END, COALESCE(w.age_14,0)),
            (3, CASE WHEN w.rowLabel='Male' THEN 'male_59' ELSE 'female_59' END, COALESCE(w.age_59,0)),
            (4, CASE WHEN w.rowLabel='Male' THEN 'male_1014' ELSE 'female_1014' END, COALESCE(w.age_1014,0)),
            (5, CASE WHEN w.rowLabel='Male' THEN 'male_1519' ELSE 'female_1519' END, COALESCE(w.age_1519,0)),
            (6, CASE WHEN w.rowLabel='Male' THEN 'male_2024' ELSE 'female_2024' END, COALESCE(w.age_2024,0)),
            (7, CASE WHEN w.rowLabel='Male' THEN 'male_2549' ELSE 'female_2549' END, COALESCE(w.age_2549,0)),
            (8, CASE WHEN w.rowLabel='Male' THEN 'male_50plus' ELSE 'female_50plus' END, COALESCE(w.age_50plus,0)),
            (9, CASE WHEN w.rowLabel='Male' THEN 'total_male' ELSE 'total_female' END, COALESCE(w.total,0))
    ) kv(ord,columnKey,value)
),
art3_kp_wide AS (
    SELECT

        COUNT(DISTINCT uniquepersonuuid)
            FILTER (
                WHERE is_kp = TRUE
                  AND kp_typology_id = 'KP_TYPE_MSM'
            ) AS msm,

        COUNT(DISTINCT uniquepersonuuid)
            FILTER (
                WHERE is_kp = TRUE
                  AND kp_typology_id = 'KP_TYPE_FSW'
            ) AS fsw,

        COUNT(DISTINCT uniquepersonuuid)
            FILTER (
                WHERE is_kp = TRUE
                  AND kp_typology_id = 'KP_TYPE_PWID'
            ) AS pwid,

        COUNT(DISTINCT uniquepersonuuid)
            FILTER (
                WHERE is_kp = TRUE
                  AND kp_typology_id = 'KP_TYPE_TG'
            ) AS tg,

        COUNT(DISTINCT uniquepersonuuid)
            FILTER (
                WHERE is_kp = TRUE
                  AND kp_typology_id =
                      'KP_TYPE_PERSONS_IN_CUSTODIAL_CENTERS'
            ) AS picc,

        COUNT(DISTINCT uniquepersonuuid)
            FILTER (
                WHERE is_kp = TRUE
            ) AS total

    FROM art3_src
),

section_art3_kp AS (
    SELECT
        'ART_3' AS section,
        'KP Typology' AS rowLabel,
        3 AS row_ord,

        kv.ord,
        kv.columnKey,
        kv.value

    FROM art3_kp_wide w
    CROSS JOIN LATERAL (
        VALUES
            (1, 'total_kp_msm', COALESCE(w.msm,0)),
            (2, 'total_kp_fsw', COALESCE(w.fsw,0)),
            (3, 'total_kp_pwid', COALESCE(w.pwid,0)),
            (4, 'total_kp_tg', COALESCE(w.tg,0)),
            (5, 'total_kp_picc', COALESCE(w.picc,0)),
            (6, 'total_kp', COALESCE(w.total,0))
    ) kv(ord,columnKey,value)
),
art4_src AS (
    SELECT *
    FROM art3_src
    WHERE currentviralload ~ '^[0-9]+$'
      AND CAST(currentviralload AS INTEGER) <= 1000
),
art4_wide AS (
    SELECT
        gender AS rowLabel,

        COUNT(DISTINCT uniquepersonuuid)
            FILTER (WHERE ageGroup = '<1') AS lt1,

        COUNT(DISTINCT uniquepersonuuid)
            FILTER (WHERE ageGroup = '1-4') AS age_14,

        COUNT(DISTINCT uniquepersonuuid)
            FILTER (WHERE ageGroup = '5-9') AS age_59,

        COUNT(DISTINCT uniquepersonuuid)
            FILTER (WHERE ageGroup = '10-14') AS age_1014,

        COUNT(DISTINCT uniquepersonuuid)
            FILTER (WHERE ageGroup = '15-19') AS age_1519,

        COUNT(DISTINCT uniquepersonuuid)
            FILTER (WHERE ageGroup = '20-24') AS age_2024,

        COUNT(DISTINCT uniquepersonuuid)
            FILTER (WHERE ageGroup = '25-49') AS age_2549,

        COUNT(DISTINCT uniquepersonuuid)
            FILTER (WHERE ageGroup = '50+') AS age_50plus,

        COUNT(DISTINCT uniquepersonuuid) AS total

    FROM art4_src
    WHERE gender IN ('Male','Female')
    GROUP BY gender
),

section_art4 AS (
    SELECT
        'ART_4' AS section,
        w.rowLabel,

        CASE
            WHEN w.rowLabel = 'Male' THEN 1
            WHEN w.rowLabel = 'Female' THEN 2
        END AS row_ord,

        kv.ord,
        kv.columnKey,
        kv.value

    FROM art4_wide w
    CROSS JOIN LATERAL (
        VALUES
            (1, CASE WHEN w.rowLabel='Male' THEN 'male_lt1' ELSE 'female_lt1' END, COALESCE(w.lt1,0)),
            (2, CASE WHEN w.rowLabel='Male' THEN 'male_14' ELSE 'female_14' END, COALESCE(w.age_14,0)),
            (3, CASE WHEN w.rowLabel='Male' THEN 'male_59' ELSE 'female_59' END, COALESCE(w.age_59,0)),
            (4, CASE WHEN w.rowLabel='Male' THEN 'male_1014' ELSE 'female_1014' END, COALESCE(w.age_1014,0)),
            (5, CASE WHEN w.rowLabel='Male' THEN 'male_1519' ELSE 'female_1519' END, COALESCE(w.age_1519,0)),
            (6, CASE WHEN w.rowLabel='Male' THEN 'male_2024' ELSE 'female_2024' END, COALESCE(w.age_2024,0)),
            (7, CASE WHEN w.rowLabel='Male' THEN 'male_2549' ELSE 'female_2549' END, COALESCE(w.age_2549,0)),
            (8, CASE WHEN w.rowLabel='Male' THEN 'male_50plus' ELSE 'female_50plus' END, COALESCE(w.age_50plus,0)),
            (9, CASE WHEN w.rowLabel='Male' THEN 'total_male' ELSE 'total_female' END, COALESCE(w.total,0))
    ) kv(ord,columnKey,value)
),
art4_kp_wide AS (
    SELECT

        COUNT(DISTINCT uniquepersonuuid)
            FILTER (
                WHERE is_kp = TRUE
                  AND kp_typology_id = 'KP_TYPE_MSM'
            ) AS msm,

        COUNT(DISTINCT uniquepersonuuid)
            FILTER (
                WHERE is_kp = TRUE
                  AND kp_typology_id = 'KP_TYPE_FSW'
            ) AS fsw,

        COUNT(DISTINCT uniquepersonuuid)
            FILTER (
                WHERE is_kp = TRUE
                  AND kp_typology_id = 'KP_TYPE_PWID'
            ) AS pwid,

        COUNT(DISTINCT uniquepersonuuid)
            FILTER (
                WHERE is_kp = TRUE
                  AND kp_typology_id = 'KP_TYPE_TG'
            ) AS tg,

        COUNT(DISTINCT uniquepersonuuid)
            FILTER (
                WHERE is_kp = TRUE
                  AND kp_typology_id =
                      'KP_TYPE_PERSONS_IN_CUSTODIAL_CENTERS'
            ) AS picc,

        COUNT(DISTINCT uniquepersonuuid)
            FILTER (
                WHERE is_kp = TRUE
            ) AS total

    FROM art4_src
),

section_art4_kp AS (
    SELECT
        'ART_4' AS section,
        'KP Typology' AS rowLabel,
        3 AS row_ord,

        kv.ord,
        kv.columnKey,
        kv.value

    FROM art4_kp_wide w
    CROSS JOIN LATERAL (
        VALUES
            (1, 'total_kp_msm', COALESCE(w.msm,0)),
            (2, 'total_kp_fsw', COALESCE(w.fsw,0)),
            (3, 'total_kp_pwid', COALESCE(w.pwid,0)),
            (4, 'total_kp_tg', COALESCE(w.tg,0)),
            (5, 'total_kp_picc', COALESCE(w.picc,0)),
            (6, 'total_kp', COALESCE(w.total,0))
    ) kv(ord,columnKey,value)
),
art5_wide AS (
    SELECT
        COUNT(DISTINCT CASE
            WHEN LOWER(currentstatus) = 'stopped treatment'
             AND currentstatusdate BETWEEN :startDate AND :endDate
            THEN uniquepersonuuid
        END) AS total_stopped_treatment,

        COUNT(DISTINCT CASE
            WHEN LOWER(currentstatus) = 'iit'
             AND currentstatusdate BETWEEN :startDate AND :endDate
            THEN uniquepersonuuid
        END) AS total_lost_to_followup,

        COUNT(DISTINCT CASE
            WHEN LOWER(currentstatus) = 'died'
             AND currentstatusdate BETWEEN :startDate AND :endDate
            THEN uniquepersonuuid
        END) AS total_dead,

        COUNT(DISTINCT CASE
            WHEN LOWER(currentstatus) IN (
                'stopped treatment',
                'iit',
                'died'
            )
            AND currentstatusdate BETWEEN :startDate AND :endDate
            THEN uniquepersonuuid
        END) AS total
    FROM all_records
),

section_art5 AS (
    SELECT
        'ART_5' AS section,
        'Treatment Interruption' AS rowLabel,
        1 AS row_ord,
        kv.ord,
        kv.columnKey,
        kv.value
    FROM art5_wide w
    CROSS JOIN LATERAL (
        VALUES
            (1, 'total_stopped_treatment',
                 COALESCE(w.total_stopped_treatment,0)),
            (2, 'total_lost_to_followup',
                 COALESCE(w.total_lost_to_followup,0)),
            (3, 'total_dead',
                 COALESCE(w.total_dead,0)),
            (4, 'total',
                 COALESCE(w.total,0))
    ) kv(ord,columnKey,value)
),
art6_wide AS (
    SELECT
        COUNT(DISTINCT CASE
            WHEN LOWER(currentstatus) = 'restarted'
             AND currentstatusdate BETWEEN :startDate AND :endDate
            THEN uniquepersonuuid
        END) AS total
    FROM all_records
),

section_art6 AS (
    SELECT
        'ART_6' AS section,
        'Restarted ART' AS rowLabel,
        1 AS row_ord,
        kv.ord,
        kv.columnKey,
        kv.value
    FROM art6_wide w
    CROSS JOIN LATERAL (
        VALUES
            (1, 'total', COALESCE(w.total,0))
    ) kv(ord,columnKey,value)
),
art7_wide AS (
    SELECT
        COUNT(DISTINCT CASE
            WHEN LOWER(currentstatus) = 'transferred out'
             AND currentstatusdate BETWEEN :startDate AND :endDate
            THEN uniquepersonuuid
        END) AS total
    FROM all_records
),
section_art7 AS (
    SELECT
        'ART_7' AS section,
        'Transferred Out' AS rowLabel,
        1 AS row_ord,

        kv.ord,
        kv.columnKey,
        kv.value

    FROM art7_wide w
    CROSS JOIN LATERAL (
        VALUES
            (1, 'total', COALESCE(w.total,0))
    ) kv(ord,columnKey,value)
),
art8_wide AS (
    SELECT
        COUNT(DISTINCT CASE
            WHEN LOWER(careentry) = 'transfer-in'
             AND currentstatusdate BETWEEN :startDate AND :endDate
            THEN uniquepersonuuid
        END) AS total
    FROM all_records
),
section_art8 AS (
    SELECT
        'ART_8' AS section,
        'Transferred In' AS rowLabel,
        1 AS row_ord,

        kv.ord,
        kv.columnKey,
        kv.value

    FROM art8_wide w
    CROSS JOIN LATERAL (
        VALUES
            (1, 'total', COALESCE(w.total,0))
    ) kv(ord,columnKey,value)
),
art9_src AS (
    SELECT *
    FROM all_records
    WHERE currentstatus = 'Active'
      AND dateOfTbScreened BETWEEN :startDate AND :endDate
      AND tbStatus IS NOT NULL
),
art9_wide AS (
    SELECT
        g.rowLabel,

        COALESCE(a.lt5, 0)      AS lt5,
        COALESCE(a.age_514, 0)  AS age_514,
        COALESCE(a.age_gt15, 0) AS age_gt15,
        COALESCE(a.total, 0)    AS total

    FROM (
        VALUES ('Male'), ('Female')
    ) g(rowLabel)

    LEFT JOIN (

        SELECT
            gender,

            COUNT(DISTINCT uniquepersonuuid)
                FILTER (WHERE age_group IN ('<1','1-4')) AS lt5,

            COUNT(DISTINCT uniquepersonuuid)
                FILTER (WHERE age_group IN ('5-9','10-14')) AS age_514,

            COUNT(DISTINCT uniquepersonuuid)
                FILTER (
                    WHERE age_group IN (
                        '15-19','20-24',
                        '25-29','30-34','35-39','40-44','45-49',
                        '50-54','55-59','60-64','65+'
                    )
                ) AS age_gt15,

            COUNT(DISTINCT uniquepersonuuid) AS total

        FROM art9_src
        WHERE gender IN ('Male','Female')
        GROUP BY gender

    ) a
        ON a.gender = g.rowLabel
),
section_art9 AS (
    SELECT
        'ART_9' AS section,
        w.rowLabel,

        CASE
            WHEN w.rowLabel = 'Male' THEN 1
            WHEN w.rowLabel = 'Female' THEN 2
        END AS row_ord,

        kv.ord,
        kv.columnKey,
        kv.value

    FROM art9_wide w

    CROSS JOIN LATERAL (
        VALUES
            (1, CASE WHEN w.rowLabel='Male' THEN 'male_lt5' ELSE 'female_lt5' END, COALESCE(w.lt5,0)),
            (2, CASE WHEN w.rowLabel='Male' THEN 'male_514' ELSE 'female_514' END, COALESCE(w.age_514,0)),
            (3, CASE WHEN w.rowLabel='Male' THEN 'male_gt15' ELSE 'female_gt15' END, COALESCE(w.age_gt15,0)),
            (4, CASE WHEN w.rowLabel='Male' THEN 'total_male' ELSE 'total_female' END, COALESCE(w.total,0))
    ) kv(ord,columnKey,value)
),
art10_src AS (
    SELECT *
    FROM all_records
    WHERE currentstatus = 'Active'
      AND dateOfTbScreened BETWEEN :startDate AND :endDate
      AND tbStatus = 'Presumptive TB'
),
art10_wide AS (
    SELECT
        g.rowLabel,

        COALESCE(a.lt5, 0)      AS lt5,
        COALESCE(a.age_514, 0)  AS age_514,
        COALESCE(a.age_gt15, 0) AS age_gt15,
        COALESCE(a.total, 0)    AS total

    FROM (
        VALUES ('Male'), ('Female')
    ) g(rowLabel)

    LEFT JOIN (

        SELECT
            gender,

            COUNT(DISTINCT uniquepersonuuid)
                FILTER (WHERE age_group IN ('<1','1-4')) AS lt5,

            COUNT(DISTINCT uniquepersonuuid)
                FILTER (WHERE age_group IN ('5-9','10-14')) AS age_514,

            COUNT(DISTINCT uniquepersonuuid)
                FILTER (
                    WHERE age_group IN (
                        '15-19','20-24',
                        '25-29','30-34','35-39','40-44','45-49',
                        '50-54','55-59','60-64','65+'
                    )
                ) AS age_gt15,

            COUNT(DISTINCT uniquepersonuuid) AS total

        FROM art10_src
        WHERE gender IN ('Male','Female')
        GROUP BY gender

    ) a
        ON a.gender = g.rowLabel
),
section_art10 AS (
    SELECT
        'ART_10' AS section,
        w.rowLabel,

        CASE
            WHEN w.rowLabel = 'Male' THEN 1
            WHEN w.rowLabel = 'Female' THEN 2
        END AS row_ord,

        kv.ord,
        kv.columnKey,
        kv.value

    FROM art10_wide w

    CROSS JOIN LATERAL (
        VALUES
            (1, CASE WHEN w.rowLabel='Male' THEN 'male_lt5' ELSE 'female_lt5' END, COALESCE(w.lt5,0)),
            (2, CASE WHEN w.rowLabel='Male' THEN 'male_514' ELSE 'female_514' END, COALESCE(w.age_514,0)),
            (3, CASE WHEN w.rowLabel='Male' THEN 'male_gt15' ELSE 'female_gt15' END, COALESCE(w.age_gt15,0)),
            (4, CASE WHEN w.rowLabel='Male' THEN 'total_male' ELSE 'total_female' END, COALESCE(w.total,0))
    ) kv(ord,columnKey,value)
),
art11_src AS (
    SELECT *
    FROM all_records
    WHERE currentstatus = 'Active'
      AND dateOfTbScreened BETWEEN :startDate AND :endDate
      AND tbStatus = 'Presumptive TB'
      AND specimenSentDate BETWEEN :startDate AND :endDate
),
art11_wide AS (
    SELECT
        g.rowLabel,

        COALESCE(a.lt5, 0)      AS lt5,
        COALESCE(a.age_514, 0)  AS age_514,
        COALESCE(a.age_gt15, 0) AS age_gt15,
        COALESCE(a.total, 0)    AS total

    FROM (
        VALUES ('Male'), ('Female')
    ) g(rowLabel)

    LEFT JOIN (

        SELECT
            gender,

            COUNT(DISTINCT uniquepersonuuid)
                FILTER (WHERE age_group IN ('<1','1-4')) AS lt5,

            COUNT(DISTINCT uniquepersonuuid)
                FILTER (WHERE age_group IN ('5-9','10-14')) AS age_514,

            COUNT(DISTINCT uniquepersonuuid)
                FILTER (
                    WHERE age_group IN (
                        '15-19','20-24',
                        '25-29','30-34','35-39','40-44','45-49',
                        '50-54','55-59','60-64','65+'
                    )
                ) AS age_gt15,

            COUNT(DISTINCT uniquepersonuuid) AS total

        FROM art11_src
        WHERE gender IN ('Male','Female')
        GROUP BY gender

    ) a
        ON a.gender = g.rowLabel
),
section_art11 AS (
    SELECT
        'ART_11' AS section,
        w.rowLabel,
        CASE
            WHEN w.rowLabel = 'Male' THEN 1
            WHEN w.rowLabel = 'Female' THEN 2
        END AS row_ord,

        kv.ord,
        kv.columnKey,
        kv.value

    FROM art11_wide w

    CROSS JOIN LATERAL (
        VALUES
            (1, CASE WHEN w.rowLabel='Male' THEN 'male_lt5' ELSE 'female_lt5' END, COALESCE(w.lt5,0)),
            (2, CASE WHEN w.rowLabel='Male' THEN 'male_514' ELSE 'female_514' END, COALESCE(w.age_514,0)),
            (3, CASE WHEN w.rowLabel='Male' THEN 'male_gt15' ELSE 'female_gt15' END, COALESCE(w.age_gt15,0)),
            (4, CASE WHEN w.rowLabel='Male' THEN 'total_male' ELSE 'total_female' END, COALESCE(w.total,0))
    ) kv(ord,columnKey,value)
),
art12_src AS (
    SELECT *
    FROM all_records
    WHERE currentstatus = 'Active'
      AND dateOfTbScreened BETWEEN :startDate AND :endDate
      AND tbStatus = 'Presumptive TB'
      AND specimenSentDate BETWEEN :startDate AND :endDate
      AND dateOfTbPositiveResult BETWEEN :startDate AND :endDate
),
art12_wide AS (
   SELECT
        g.rowLabel,

        COALESCE(a.lt5, 0)      AS lt5,
        COALESCE(a.age_514, 0)  AS age_514,
        COALESCE(a.age_gt15, 0) AS age_gt15,
        COALESCE(a.total, 0)    AS total

    FROM (
        VALUES ('Male'), ('Female')
    ) g(rowLabel)

    LEFT JOIN (
        SELECT
            gender,
            COUNT(DISTINCT uniquepersonuuid)
                FILTER (WHERE age_group IN ('<1','1-4')) AS lt5,

            COUNT(DISTINCT uniquepersonuuid)
                FILTER (WHERE age_group IN ('5-9','10-14')) AS age_514,

            COUNT(DISTINCT uniquepersonuuid)
                FILTER (
                    WHERE age_group IN (
                        '15-19','20-24',
                        '25-29','30-34','35-39','40-44','45-49',
                        '50-54','55-59','60-64','65+'
                    )
                ) AS age_gt15,

            COUNT(DISTINCT uniquepersonuuid) AS total

        FROM art12_src
        WHERE gender IN ('Male','Female')
        GROUP BY gender

    ) a
        ON a.gender = g.rowLabel
),
section_art12 AS (
    SELECT
        'ART_12' AS section,
        w.rowLabel,
        CASE
            WHEN w.rowLabel = 'Male' THEN 1
            WHEN w.rowLabel = 'Female' THEN 2
        END AS row_ord,

        kv.ord,
        kv.columnKey,
        kv.value

    FROM art12_wide w

    CROSS JOIN LATERAL (
        VALUES
            (1, CASE WHEN w.rowLabel='Male' THEN 'male_lt5' ELSE 'female_lt5' END, COALESCE(w.lt5,0)),
            (2, CASE WHEN w.rowLabel='Male' THEN 'male_514' ELSE 'female_514' END, COALESCE(w.age_514,0)),
            (3, CASE WHEN w.rowLabel='Male' THEN 'male_gt15' ELSE 'female_gt15' END, COALESCE(w.age_gt15,0)),
            (4, CASE WHEN w.rowLabel='Male' THEN 'total_male' ELSE 'total_female' END, COALESCE(w.total,0))
    ) kv(ord,columnKey,value)
),
art13_src AS (
    SELECT *
    FROM all_records
    WHERE currentstatus = 'Active'
      AND dateOfTbScreened BETWEEN :startDate AND :endDate
      AND tbStatus = 'Presumptive TB'
      AND specimenSentDate BETWEEN :startDate AND :endDate
      AND dateOfTbPositiveResult BETWEEN :startDate AND :endDate
      AND tbTreatmentStartDateRaw BETWEEN :startDate AND :endDate
),
art13_wide AS (
    SELECT
        g.rowLabel,

        COALESCE(a.lt5, 0)      AS lt5,
        COALESCE(a.age_514, 0)  AS age_514,
        COALESCE(a.age_gt15, 0) AS age_gt15,
        COALESCE(a.total, 0)    AS total

    FROM (
        VALUES ('Male'), ('Female')
    ) g(rowLabel)

    LEFT JOIN (

        SELECT
            gender,

            COUNT(DISTINCT uniquepersonuuid)
                FILTER (WHERE age_group IN ('<1','1-4')) AS lt5,

            COUNT(DISTINCT uniquepersonuuid)
                FILTER (WHERE age_group IN ('5-9','10-14')) AS age_514,

            COUNT(DISTINCT uniquepersonuuid)
                FILTER (
                    WHERE age_group IN (
                        '15-19','20-24',
                        '25-29','30-34','35-39','40-44','45-49',
                        '50-54','55-59','60-64','65+'
                    )
                ) AS age_gt15,

            COUNT(DISTINCT uniquepersonuuid) AS total

        FROM art13_src
        WHERE gender IN ('Male','Female')
        GROUP BY gender

    ) a
        ON a.gender = g.rowLabel
),
section_art13 AS (
    SELECT
        'ART_13' AS section,
        w.rowLabel,
        CASE
            WHEN w.rowLabel = 'Male' THEN 1
            WHEN w.rowLabel = 'Female' THEN 2
        END AS row_ord,

        kv.ord,
        kv.columnKey,
        kv.value

    FROM art13_wide w

    CROSS JOIN LATERAL (
        VALUES
            (1, CASE WHEN w.rowLabel='Male' THEN 'male_lt5' ELSE 'female_lt5' END, COALESCE(w.lt5,0)),
            (2, CASE WHEN w.rowLabel='Male' THEN 'male_514' ELSE 'female_514' END, COALESCE(w.age_514,0)),
            (3, CASE WHEN w.rowLabel='Male' THEN 'male_gt15' ELSE 'female_gt15' END, COALESCE(w.age_gt15,0)),
            (4, CASE WHEN w.rowLabel='Male' THEN 'total_male' ELSE 'total_female' END, COALESCE(w.total,0))
    ) kv(ord,columnKey,value)
),
tpt_regimens AS (
    SELECT '6H' AS regimen, 1 AS sort_order
    UNION ALL
    SELECT '3HP', 2
    UNION ALL
    SELECT '3RH', 3
),

tpt_regimen_wide AS (

    /* 6H */
    SELECT
        '6H' AS regimen,

        COUNT(DISTINCT CASE
            WHEN uniquepersonuuid IS NOT NULL
             AND gender = 'Male'
             AND age_group IN ('<1','1-4')
             AND currentstatus = 'Active'
             AND pharm_6h_start_date BETWEEN :startDate AND :endDate
        THEN uniquepersonuuid END) AS male_lt5,

        COUNT(DISTINCT CASE
            WHEN uniquepersonuuid IS NOT NULL
             AND gender = 'Female'
             AND age_group IN ('<1','1-4')
             AND currentstatus = 'Active'
             AND pharm_6h_start_date BETWEEN :startDate AND :endDate
        THEN uniquepersonuuid END) AS female_lt5,

        COUNT(DISTINCT CASE
            WHEN uniquepersonuuid IS NOT NULL
             AND gender = 'Male'
             AND age_group IN ('5-9','10-14')
             AND currentstatus = 'Active'
             AND pharm_6h_start_date BETWEEN :startDate AND :endDate
        THEN uniquepersonuuid END) AS male_514,

        COUNT(DISTINCT CASE
            WHEN uniquepersonuuid IS NOT NULL
             AND gender = 'Female'
             AND age_group IN ('5-9','10-14')
             AND currentstatus = 'Active'
             AND pharm_6h_start_date BETWEEN :startDate AND :endDate
        THEN uniquepersonuuid END) AS female_514,

        COUNT(DISTINCT CASE
            WHEN uniquepersonuuid IS NOT NULL
             AND gender = 'Male'
             AND age_group NOT IN ('<1','1-4','5-9','10-14')
             AND currentstatus = 'Active'
             AND pharm_6h_start_date BETWEEN :startDate AND :endDate
        THEN uniquepersonuuid END) AS male_15plus,

        COUNT(DISTINCT CASE
            WHEN uniquepersonuuid IS NOT NULL
             AND gender = 'Female'
             AND age_group NOT IN ('<1','1-4','5-9','10-14')
             AND currentstatus = 'Active'
             AND pharm_6h_start_date BETWEEN :startDate AND :endDate
        THEN uniquepersonuuid END) AS female_15plus,

        COUNT(DISTINCT CASE
            WHEN uniquepersonuuid IS NOT NULL
             AND currentstatus = 'Active'
             AND pharm_6h_start_date BETWEEN :startDate AND :endDate
        THEN uniquepersonuuid END) AS total

    FROM all_records

    UNION ALL

    /* 3HP */
    SELECT
        '3HP',

        COUNT(DISTINCT CASE
            WHEN uniquepersonuuid IS NOT NULL
             AND gender = 'Male'
             AND age_group IN ('<1','1-4')
             AND currentstatus = 'Active'
             AND pharm_3hp_start_date BETWEEN :startDate AND :endDate
        THEN uniquepersonuuid END),

        COUNT(DISTINCT CASE
            WHEN uniquepersonuuid IS NOT NULL
             AND gender = 'Female'
             AND age_group IN ('<1','1-4')
             AND currentstatus = 'Active'
             AND pharm_3hp_start_date BETWEEN :startDate AND :endDate
        THEN uniquepersonuuid END),

        COUNT(DISTINCT CASE
            WHEN uniquepersonuuid IS NOT NULL
             AND gender = 'Male'
             AND age_group IN ('5-9','10-14')
             AND currentstatus = 'Active'
             AND pharm_3hp_start_date BETWEEN :startDate AND :endDate
        THEN uniquepersonuuid END),

        COUNT(DISTINCT CASE
            WHEN uniquepersonuuid IS NOT NULL
             AND gender = 'Female'
             AND age_group IN ('5-9','10-14')
             AND currentstatus = 'Active'
             AND pharm_3hp_start_date BETWEEN :startDate AND :endDate
        THEN uniquepersonuuid END),

        COUNT(DISTINCT CASE
            WHEN uniquepersonuuid IS NOT NULL
             AND gender = 'Male'
             AND age_group NOT IN ('<1','1-4','5-9','10-14')
             AND currentstatus = 'Active'
             AND pharm_3hp_start_date BETWEEN :startDate AND :endDate
        THEN uniquepersonuuid END),

        COUNT(DISTINCT CASE
            WHEN uniquepersonuuid IS NOT NULL
             AND gender = 'Female'
             AND age_group NOT IN ('<1','1-4','5-9','10-14')
             AND currentstatus = 'Active'
             AND pharm_3hp_start_date BETWEEN :startDate AND :endDate
        THEN uniquepersonuuid END),

        COUNT(DISTINCT CASE
            WHEN uniquepersonuuid IS NOT NULL
             AND currentstatus='Active'
             AND pharm_3hp_start_date BETWEEN :startDate AND :endDate
        THEN uniquepersonuuid END)

    FROM all_records

    UNION ALL

    /* 3RH */
    SELECT
        '3RH',

        COUNT(DISTINCT CASE
            WHEN uniquepersonuuid IS NOT NULL
             AND gender='Male'
             AND age_group IN ('<1','1-4')
             AND currentstatus='Active'
             AND pharm_3rh_start_date BETWEEN :startDate AND :endDate
        THEN uniquepersonuuid END),

        COUNT(DISTINCT CASE
            WHEN uniquepersonuuid IS NOT NULL
             AND gender='Female'
             AND age_group IN ('<1','1-4')
             AND currentstatus='Active'
             AND pharm_3rh_start_date BETWEEN :startDate AND :endDate
        THEN uniquepersonuuid END),

        COUNT(DISTINCT CASE
            WHEN uniquepersonuuid IS NOT NULL
             AND gender='Male'
             AND age_group IN ('5-9','10-14')
             AND currentstatus='Active'
             AND pharm_3rh_start_date BETWEEN :startDate AND :endDate
        THEN uniquepersonuuid END),

        COUNT(DISTINCT CASE
            WHEN uniquepersonuuid IS NOT NULL
             AND gender='Female'
             AND age_group IN ('5-9','10-14')
             AND currentstatus='Active'
             AND pharm_3rh_start_date BETWEEN :startDate AND :endDate
        THEN uniquepersonuuid END),

        COUNT(DISTINCT CASE
            WHEN uniquepersonuuid IS NOT NULL
             AND gender='Male'
             AND age_group NOT IN ('<1','1-4','5-9','10-14')
             AND currentstatus='Active'
             AND pharm_3rh_start_date BETWEEN :startDate AND :endDate
        THEN uniquepersonuuid END),

        COUNT(DISTINCT CASE
            WHEN uniquepersonuuid IS NOT NULL
             AND gender='Female'
             AND age_group NOT IN ('<1','1-4','5-9','10-14')
             AND currentstatus='Active'
             AND pharm_3rh_start_date BETWEEN :startDate AND :endDate
        THEN uniquepersonuuid END),

        COUNT(DISTINCT CASE
            WHEN uniquepersonuuid IS NOT NULL
             AND currentstatus='Active'
             AND pharm_3rh_start_date BETWEEN :startDate AND :endDate
        THEN uniquepersonuuid END)

    FROM all_records
),

section_art14 AS (

    SELECT
        'ART_14' AS section,
        1 AS row_ord,
        CASE r.regimen
            WHEN '6H' THEN '6H (subset of ART14)'
            WHEN '3HP' THEN '3HP (subset of ART14)'
            WHEN '3RH' THEN '3RH (subset of ART14)'
        END AS rowLabel,

        r.sort_order,

        kv.ord,
        kv.columnKey,
        kv.value

    FROM tpt_regimens r

    LEFT JOIN tpt_regimen_wide w
        ON r.regimen = w.regimen

    CROSS JOIN LATERAL (
        VALUES
            (1,'male_lt5',      COALESCE(w.male_lt5,0)),
            (2,'male_514',      COALESCE(w.male_514,0)),
            (3,'male_15plus',   COALESCE(w.male_15plus,0)),
            (4,'female_lt5',    COALESCE(w.female_lt5,0)),
            (5,'female_514',    COALESCE(w.female_514,0)),
            (6,'female_15plus', COALESCE(w.female_15plus,0)),
            (7,'total',         COALESCE(w.total,0))
    ) kv(ord, columnKey, value)
),
tpt_completed_wide AS (
SELECT
    '6H' AS regimen,

    COUNT(DISTINCT CASE
        WHEN gender='Male'
         AND age_group IN ('<1','1-4')
         AND currentstatus='Active'
         AND pharm_6h_start_date IS NOT NULL
         AND tptCompletionStatusRaw='Treatment Completed'
         AND tptCompletionDateRaw BETWEEN :startDate AND :endDate
    THEN uniquepersonuuid END) AS male_lt5,

    COUNT(DISTINCT CASE
        WHEN gender='Female'
         AND age_group IN ('<1','1-4')
         AND currentstatus='Active'
         AND pharm_6h_start_date IS NOT NULL
         AND tptCompletionStatusRaw='Treatment Completed'
         AND tptCompletionDateRaw BETWEEN :startDate AND :endDate
    THEN uniquepersonuuid END) AS female_lt5,

    COUNT(DISTINCT CASE
        WHEN gender='Male'
         AND age_group IN ('5-9','10-14')
         AND currentstatus='Active'
         AND pharm_6h_start_date IS NOT NULL
         AND tptCompletionStatusRaw='Treatment Completed'
         AND tptCompletionDateRaw BETWEEN :startDate AND :endDate
    THEN uniquepersonuuid END) AS male_514,

    COUNT(DISTINCT CASE
        WHEN gender='Female'
         AND age_group IN ('5-9','10-14')
         AND currentstatus='Active'
         AND pharm_6h_start_date IS NOT NULL
         AND tptCompletionStatusRaw='Treatment Completed'
         AND tptCompletionDateRaw BETWEEN :startDate AND :endDate
    THEN uniquepersonuuid END) AS female_514,

    COUNT(DISTINCT CASE
        WHEN gender='Male'
         AND age_group NOT IN ('<1','1-4','5-9','10-14')
         AND currentstatus='Active'
         AND pharm_6h_start_date IS NOT NULL
         AND tptCompletionStatusRaw='Treatment Completed'
         AND tptCompletionDateRaw BETWEEN :startDate AND :endDate
    THEN uniquepersonuuid END) AS male_15plus,

    COUNT(DISTINCT CASE
        WHEN gender='Female'
         AND age_group NOT IN ('<1','1-4','5-9','10-14')
         AND currentstatus='Active'
         AND pharm_6h_start_date IS NOT NULL
         AND tptCompletionStatusRaw='Treatment Completed'
         AND tptCompletionDateRaw BETWEEN :startDate AND :endDate
    THEN uniquepersonuuid END) AS female_15plus,

    COUNT(DISTINCT CASE
        WHEN currentstatus='Active'
         AND pharm_6h_start_date IS NOT NULL
         AND tptCompletionStatusRaw='Treatment Completed'
         AND tptCompletionDateRaw BETWEEN :startDate AND :endDate
    THEN uniquepersonuuid END) AS total

FROM all_records
),
section_art15 AS (
    SELECT
        'ART_15' AS section,
        1 AS row_ord,

        CASE r.regimen
            WHEN '6H' THEN '6H (subset of ART15)'
            WHEN '3HP' THEN '3HP (subset of ART15)'
            WHEN '3RH' THEN '3RH (subset of ART15)'
        END AS rowLabel,

        r.sort_order,

        kv.ord,
        kv.columnKey,
        kv.value

    FROM tpt_regimens r
    LEFT JOIN tpt_completed_wide w
        ON r.regimen = w.regimen

    CROSS JOIN LATERAL (
        VALUES
            (1,'male_lt5',COALESCE(w.male_lt5,0)),
            (2,'male_514',COALESCE(w.male_514,0)),
            (3,'male_15plus',COALESCE(w.male_15plus,0)),
            (4,'female_lt5',COALESCE(w.female_lt5,0)),
            (5,'female_514',COALESCE(w.female_514,0)),
            (6,'female_15plus',COALESCE(w.female_15plus,0)),
            (7,'total',COALESCE(w.total,0))
    ) kv(ord,columnKey,value)

),
tpt_ever_received_wide AS (

    /* 6H */
    SELECT
        '6H' AS regimen,

        COUNT(DISTINCT CASE
            WHEN uniquepersonuuid IS NOT NULL
             AND gender='Male'
             AND age_group IN ('<1','1-4')
             AND currentstatus='Active'
             AND pharm_6h_any_date <= :endDate
        THEN uniquepersonuuid END) AS male_lt5,

        COUNT(DISTINCT CASE
            WHEN uniquepersonuuid IS NOT NULL
             AND gender='Female'
             AND age_group IN ('<1','1-4')
             AND currentstatus='Active'
             AND pharm_6h_any_date <= :endDate
        THEN uniquepersonuuid END) AS female_lt5,

        COUNT(DISTINCT CASE
            WHEN uniquepersonuuid IS NOT NULL
             AND gender='Male'
             AND age_group IN ('5-9','10-14')
             AND currentstatus='Active'
             AND pharm_6h_any_date <= :endDate
        THEN uniquepersonuuid END) AS male_514,

        COUNT(DISTINCT CASE
            WHEN uniquepersonuuid IS NOT NULL
             AND gender='Female'
             AND age_group IN ('5-9','10-14')
             AND currentstatus='Active'
             AND pharm_6h_any_date <= :endDate
        THEN uniquepersonuuid END) AS female_514,

        COUNT(DISTINCT CASE
            WHEN uniquepersonuuid IS NOT NULL
             AND gender='Male'
             AND age_group NOT IN ('<1','1-4','5-9','10-14')
             AND currentstatus='Active'
             AND pharm_6h_any_date <= :endDate
        THEN uniquepersonuuid END) AS male_15plus,

        COUNT(DISTINCT CASE
            WHEN uniquepersonuuid IS NOT NULL
             AND gender='Female'
             AND age_group NOT IN ('<1','1-4','5-9','10-14')
             AND currentstatus='Active'
             AND pharm_6h_any_date <= :endDate
        THEN uniquepersonuuid END) AS female_15plus,

        COUNT(DISTINCT CASE
            WHEN uniquepersonuuid IS NOT NULL
             AND currentstatus='Active'
             AND pharm_6h_any_date <= :endDate
        THEN uniquepersonuuid END) AS total

    FROM all_records

    UNION ALL

    /* 3HP */
    SELECT
        '3HP',

        COUNT(DISTINCT CASE WHEN gender='Male'   AND age_group IN ('<1','1-4')      AND currentstatus='Active' AND pharm_3hp_any_date <= :endDate THEN uniquepersonuuid END),
        COUNT(DISTINCT CASE WHEN gender='Female' AND age_group IN ('<1','1-4')      AND currentstatus='Active' AND pharm_3hp_any_date <= :endDate THEN uniquepersonuuid END),

        COUNT(DISTINCT CASE WHEN gender='Male'   AND age_group IN ('5-9','10-14')   AND currentstatus='Active' AND pharm_3hp_any_date <= :endDate THEN uniquepersonuuid END),
        COUNT(DISTINCT CASE WHEN gender='Female' AND age_group IN ('5-9','10-14')   AND currentstatus='Active' AND pharm_3hp_any_date <= :endDate THEN uniquepersonuuid END),

        COUNT(DISTINCT CASE WHEN gender='Male'   AND age_group NOT IN ('<1','1-4','5-9','10-14') AND currentstatus='Active' AND pharm_3hp_any_date <= :endDate THEN uniquepersonuuid END),
        COUNT(DISTINCT CASE WHEN gender='Female' AND age_group NOT IN ('<1','1-4','5-9','10-14') AND currentstatus='Active' AND pharm_3hp_any_date <= :endDate THEN uniquepersonuuid END),

        COUNT(DISTINCT CASE
            WHEN currentstatus='Active'
             AND pharm_3hp_any_date <= :endDate
        THEN uniquepersonuuid END)

    FROM all_records

    UNION ALL

    /* 3RH */
    SELECT
        '3RH',

        COUNT(DISTINCT CASE WHEN gender='Male'   AND age_group IN ('<1','1-4')      AND currentstatus='Active' AND pharm_3rh_any_date <= :endDate THEN uniquepersonuuid END),
        COUNT(DISTINCT CASE WHEN gender='Female' AND age_group IN ('<1','1-4')      AND currentstatus='Active' AND pharm_3rh_any_date <= :endDate THEN uniquepersonuuid END),

        COUNT(DISTINCT CASE WHEN gender='Male'   AND age_group IN ('5-9','10-14')   AND currentstatus='Active' AND pharm_3rh_any_date <= :endDate THEN uniquepersonuuid END),
        COUNT(DISTINCT CASE WHEN gender='Female' AND age_group IN ('5-9','10-14')   AND currentstatus='Active' AND pharm_3rh_any_date <= :endDate THEN uniquepersonuuid END),

        COUNT(DISTINCT CASE WHEN gender='Male'   AND age_group NOT IN ('<1','1-4','5-9','10-14') AND currentstatus='Active' AND pharm_3rh_any_date <= :endDate THEN uniquepersonuuid END),
        COUNT(DISTINCT CASE WHEN gender='Female' AND age_group NOT IN ('<1','1-4','5-9','10-14') AND currentstatus='Active' AND pharm_3rh_any_date <= :endDate THEN uniquepersonuuid END),

        COUNT(DISTINCT CASE
            WHEN currentstatus='Active'
             AND pharm_3rh_any_date <= :endDate
        THEN uniquepersonuuid END)

    FROM all_records
),
section_art16 AS (

    SELECT
        'ART_16' AS section,
        1 AS row_ord,

        CASE r.regimen
            WHEN '6H'  THEN '6H (subset of ART16)'
            WHEN '3HP' THEN '3HP (subset of ART16)'
            WHEN '3RH' THEN '3RH (subset of ART16)'
        END AS rowLabel,

        r.sort_order,

        kv.ord,
        kv.columnKey,
        kv.value

    FROM tpt_regimens r

    LEFT JOIN tpt_ever_received_wide w
        ON r.regimen = w.regimen

    CROSS JOIN LATERAL (
        VALUES
            (1,'male_lt5',      COALESCE(w.male_lt5,0)),
            (2,'male_514',      COALESCE(w.male_514,0)),
            (3,'male_15plus',   COALESCE(w.male_15plus,0)),
            (4,'female_lt5',    COALESCE(w.female_lt5,0)),
            (5,'female_514',    COALESCE(w.female_514,0)),
            (6,'female_15plus', COALESCE(w.female_15plus,0)),
            (7,'total',         COALESCE(w.total,0))
    ) kv(ord,columnKey,value)
),
art17_indicators AS (
    SELECT
        'Number of people living with HIV newly enrolled during the month' AS indicator,
        1 AS sort_order
),

total_newly_art_enrolled_wide AS (

    SELECT

        COUNT(DISTINCT CASE
            WHEN uniquepersonuuid IS NOT NULL
             AND gender = 'Male'
             AND age_years < 5
             AND dateenrolled BETWEEN :startDate AND :endDate
             AND LOWER(careentry) <> 'transfer-in'
        THEN uniquepersonuuid END) AS male_lt5,

        COUNT(DISTINCT CASE
            WHEN uniquepersonuuid IS NOT NULL
             AND gender = 'Female'
             AND age_years < 5
             AND dateenrolled BETWEEN :startDate AND :endDate
             AND LOWER(careentry) <> 'transfer-in'
        THEN uniquepersonuuid END) AS female_lt5,

        COUNT(DISTINCT CASE
            WHEN uniquepersonuuid IS NOT NULL
             AND gender = 'Male'
             AND age_years BETWEEN 5 AND 14
             AND dateenrolled BETWEEN :startDate AND :endDate
             AND LOWER(careentry) <> 'transfer-in'
        THEN uniquepersonuuid END) AS male_514,

        COUNT(DISTINCT CASE
            WHEN uniquepersonuuid IS NOT NULL
             AND gender = 'Female'
             AND age_years BETWEEN 5 AND 14
             AND dateenrolled BETWEEN :startDate AND :endDate
             AND LOWER(careentry) <> 'transfer-in'
        THEN uniquepersonuuid END) AS female_514,

        COUNT(DISTINCT CASE
            WHEN uniquepersonuuid IS NOT NULL
             AND gender = 'Male'
             AND age_years >= 15
             AND dateenrolled BETWEEN :startDate AND :endDate
             AND LOWER(careentry) <> 'transfer-in'
        THEN uniquepersonuuid END) AS male_15plus,

        COUNT(DISTINCT CASE
            WHEN uniquepersonuuid IS NOT NULL
             AND gender = 'Female'
             AND age_years >= 15
             AND dateenrolled BETWEEN :startDate AND :endDate
             AND LOWER(careentry) <> 'transfer-in'
        THEN uniquepersonuuid END) AS female_15plus,

        COUNT(DISTINCT CASE
            WHEN uniquepersonuuid IS NOT NULL
             AND dateenrolled BETWEEN :startDate AND :endDate
             AND LOWER(careentry) <> 'transfer-in'
        THEN uniquepersonuuid END) AS total

    FROM all_records
),
section_art17 AS (
    SELECT
        'ART_17' AS section,
        1 AS row_ord,
        a.indicator AS rowLabel,
        a.sort_order,

        kv.ord,
        kv.columnKey,
        kv.value

    FROM art17_indicators a

    LEFT JOIN total_newly_art_enrolled_wide w
        ON TRUE

    CROSS JOIN LATERAL (
        VALUES
            (1,'male_lt5',      COALESCE(w.male_lt5,0)),
            (2,'male_514',      COALESCE(w.male_514,0)),
            (3,'male_15plus',   COALESCE(w.male_15plus,0)),
            (4,'female_lt5',    COALESCE(w.female_lt5,0)),
            (5,'female_514',    COALESCE(w.female_514,0)),
            (6,'female_15plus', COALESCE(w.female_15plus,0)),
            (7,'total',         COALESCE(w.total,0))
    ) kv(ord,columnKey,value)
),
art18_categories AS (
    SELECT 'NEWLY_ENROLLED' AS category, 1 AS sort_order
    UNION ALL
    SELECT 'UNSUPPRESSED', 2
    UNION ALL
    SELECT 'ACTIVE_RESTART', 3
),
total_plhiv_with_who_clinical_stage_3_and_4_wide AS (

    /* ==========================================================
       NEWLY ENROLLED
    ========================================================== */

    SELECT
        'NEWLY_ENROLLED' AS category,

        COUNT(DISTINCT CASE
            WHEN uniquepersonuuid IS NOT NULL
             AND gender = 'Male'
             AND age_years < 5
             AND dateenrolled BETWEEN :startDate AND :endDate
             AND visit_date BETWEEN :startDate AND :endDate
             AND (
                    who_staging_id IN ('121','122')
                 OR CAST(NULLIF(cd4_data->>'cd4_result','') AS NUMERIC) < 200
             )
        THEN uniquepersonuuid END) AS male_lt5,

        COUNT(DISTINCT CASE
            WHEN uniquepersonuuid IS NOT NULL
             AND gender = 'Female'
             AND age_years < 5
             AND dateenrolled BETWEEN :startDate AND :endDate
             AND visit_date BETWEEN :startDate AND :endDate
             AND (
                    who_staging_id IN ('121','122')
                 OR CAST(NULLIF(cd4_data->>'cd4_result','') AS NUMERIC) < 200
             )
        THEN uniquepersonuuid END) AS female_lt5,

        COUNT(DISTINCT CASE
            WHEN uniquepersonuuid IS NOT NULL
             AND gender = 'Male'
             AND age_years BETWEEN 5 AND 14
             AND dateenrolled BETWEEN :startDate AND :endDate
             AND visit_date BETWEEN :startDate AND :endDate
             AND (
                    who_staging_id IN ('121','122')
                 OR CAST(NULLIF(cd4_data->>'cd4_result','') AS NUMERIC) < 200
             )
        THEN uniquepersonuuid END) AS male_514,

        COUNT(DISTINCT CASE
            WHEN uniquepersonuuid IS NOT NULL
             AND gender = 'Female'
             AND age_years BETWEEN 5 AND 14
             AND dateenrolled BETWEEN :startDate AND :endDate
             AND visit_date BETWEEN :startDate AND :endDate
             AND (
                    who_staging_id IN ('121','122')
                 OR CAST(NULLIF(cd4_data->>'cd4_result','') AS NUMERIC) < 200
             )
        THEN uniquepersonuuid END) AS female_514,

        COUNT(DISTINCT CASE
            WHEN uniquepersonuuid IS NOT NULL
             AND gender = 'Male'
             AND age_years >= 15
             AND dateenrolled BETWEEN :startDate AND :endDate
             AND visit_date BETWEEN :startDate AND :endDate
             AND (
                    who_staging_id IN ('121','122')
                 OR CAST(NULLIF(cd4_data->>'cd4_result','') AS NUMERIC) < 200
             )
        THEN uniquepersonuuid END) AS male_15plus,

        COUNT(DISTINCT CASE
            WHEN uniquepersonuuid IS NOT NULL
             AND gender = 'Female'
             AND age_years >= 15
             AND dateenrolled BETWEEN :startDate AND :endDate
             AND visit_date BETWEEN :startDate AND :endDate
             AND (
                    who_staging_id IN ('121','122')
                 OR CAST(NULLIF(cd4_data->>'cd4_result','') AS NUMERIC) < 200
             )
        THEN uniquepersonuuid END) AS female_15plus,

        COUNT(DISTINCT CASE
            WHEN uniquepersonuuid IS NOT NULL
             AND dateenrolled BETWEEN :startDate AND :endDate
             AND visit_date BETWEEN :startDate AND :endDate
             AND (
                    who_staging_id IN ('121','122')
                 OR CAST(NULLIF(cd4_data->>'cd4_result','') AS NUMERIC) < 200
             )
        THEN uniquepersonuuid END) AS total

    FROM all_records

    UNION ALL

    /* ==========================================================
       UNSUPPRESSED
    ========================================================== */

    SELECT
        'UNSUPPRESSED',

        COUNT(DISTINCT CASE
            WHEN uniquepersonuuid IS NOT NULL
             AND gender='Male'
             AND age_years < 5
             AND dateenrolled BETWEEN :startDate AND :endDate
             AND visit_date BETWEEN :startDate AND :endDate
             AND (
                    who_staging_id IN ('121','122')
                 OR CAST(NULLIF(cd4_data->>'cd4_result','') AS NUMERIC) < 200
             )
             AND (
                    EXTRACT(YEAR FROM AGE(:endDate, artstartdate))*12
                  + EXTRACT(MONTH FROM AGE(:endDate, artstartdate))
                 ) >= 6
             AND currentviralload IS NOT NULL
             AND currentviralload <> 'Failed'
             AND (
                    EXTRACT(YEAR FROM AGE(:endDate,dateofcurrentviralload))*12
                  + EXTRACT(MONTH FROM AGE(:endDate,dateofcurrentviralload))
                 ) < 12
             AND clean_currentviralload > 1000
        THEN uniquepersonuuid END),

        COUNT(DISTINCT CASE
            WHEN uniquepersonuuid IS NOT NULL
             AND gender='Female'
             AND age_years < 5
             AND dateenrolled BETWEEN :startDate AND :endDate
             AND visit_date BETWEEN :startDate AND :endDate
             AND (
                    who_staging_id IN ('121','122')
                 OR CAST(NULLIF(cd4_data->>'cd4_result','') AS NUMERIC) < 200
             )
             AND (
                    EXTRACT(YEAR FROM AGE(:endDate, artstartdate))*12
                  + EXTRACT(MONTH FROM AGE(:endDate, artstartdate))
                 ) >= 6
             AND currentviralload IS NOT NULL
             AND currentviralload <> 'Failed'
             AND (
                    EXTRACT(YEAR FROM AGE(:endDate,dateofcurrentviralload))*12
                  + EXTRACT(MONTH FROM AGE(:endDate,dateofcurrentviralload))
                 ) < 12
             AND clean_currentviralload > 1000
        THEN uniquepersonuuid END),

        COUNT(DISTINCT CASE
            WHEN uniquepersonuuid IS NOT NULL
             AND gender='Male'
             AND age_years BETWEEN 5 AND 14
             AND dateenrolled BETWEEN :startDate AND :endDate
             AND clean_currentviralload > 1000
             AND (
    who_staging_id IN ('121','122')
    OR (
        cd4_data->>'cd4_result' ~ '^[0-9]+(\.[0-9]+)?$'
        AND CAST(cd4_data->>'cd4_result' AS NUMERIC) < 200
    )
)
        THEN uniquepersonuuid END),

        COUNT(DISTINCT CASE
            WHEN uniquepersonuuid IS NOT NULL
             AND gender='Female'
             AND age_years BETWEEN 5 AND 14
             AND dateenrolled BETWEEN :startDate AND :endDate
             AND CAST(currentviralload AS INTEGER) > 1000
             AND (
    who_staging_id IN ('121','122')
    OR (
        cd4_data->>'cd4_result' ~ '^[0-9]+(\.[0-9]+)?$'
        AND CAST(cd4_data->>'cd4_result' AS NUMERIC) < 200
    )
)
        THEN uniquepersonuuid END),

        COUNT(DISTINCT CASE
            WHEN uniquepersonuuid IS NOT NULL
             AND gender='Male'
             AND age_years >= 15
             AND clean_currentviralload > 1000
             AND (
    who_staging_id IN ('121','122')
    OR (
        cd4_data->>'cd4_result' ~ '^[0-9]+(\.[0-9]+)?$'
        AND CAST(cd4_data->>'cd4_result' AS NUMERIC) < 200
    )
)
        THEN uniquepersonuuid END),

        COUNT(DISTINCT CASE
            WHEN uniquepersonuuid IS NOT NULL
             AND gender='Female'
             AND age_years >= 15
             AND clean_currentviralload > 1000
             AND (
    who_staging_id IN ('121','122')
    OR (
        cd4_data->>'cd4_result' ~ '^[0-9]+(\.[0-9]+)?$'
        AND CAST(cd4_data->>'cd4_result' AS NUMERIC) < 200
    )
)
        THEN uniquepersonuuid END),

        COUNT(DISTINCT CASE
            WHEN uniquepersonuuid IS NOT NULL
             AND clean_currentviralload > 1000
             AND (
    who_staging_id IN ('121','122')
    OR (
        cd4_data->>'cd4_result' ~ '^[0-9]+(\.[0-9]+)?$'
        AND CAST(cd4_data->>'cd4_result' AS NUMERIC) < 200
    )
)
        THEN uniquepersonuuid END)

    FROM all_records

    UNION ALL

    /* ==========================================================
       ACTIVE RESTART
    ========================================================== */

    SELECT
        'ACTIVE_RESTART',

        COUNT(DISTINCT CASE
            WHEN uniquepersonuuid IS NOT NULL
             AND gender='Male'
             AND age_years < 5
             AND LOWER(currentstatus)='active restart'
             AND (
    who_staging_id IN ('121','122')
    OR (
        cd4_data->>'cd4_result' ~ '^[0-9]+(\.[0-9]+)?$'
        AND CAST(cd4_data->>'cd4_result' AS NUMERIC) < 200
    )
)
        THEN uniquepersonuuid END),

        COUNT(DISTINCT CASE
            WHEN uniquepersonuuid IS NOT NULL
             AND gender='Female'
             AND age_years < 5
             AND LOWER(currentstatus)='active restart'
             AND (
    who_staging_id IN ('121','122')
    OR (
        cd4_data->>'cd4_result' ~ '^[0-9]+(\.[0-9]+)?$'
        AND CAST(cd4_data->>'cd4_result' AS NUMERIC) < 200
    )
)
        THEN uniquepersonuuid END),

        COUNT(DISTINCT CASE
            WHEN uniquepersonuuid IS NOT NULL
             AND gender='Male'
             AND age_years BETWEEN 5 AND 14
             AND LOWER(currentstatus)='active restart'
             AND (
    who_staging_id IN ('121','122')
    OR (
        cd4_data->>'cd4_result' ~ '^[0-9]+(\.[0-9]+)?$'
        AND CAST(cd4_data->>'cd4_result' AS NUMERIC) < 200
    )
)
        THEN uniquepersonuuid END),

        COUNT(DISTINCT CASE
            WHEN uniquepersonuuid IS NOT NULL
             AND gender='Female'
             AND age_years BETWEEN 5 AND 14
             AND LOWER(currentstatus)='active restart'
             AND (
    who_staging_id IN ('121','122')
    OR (
        cd4_data->>'cd4_result' ~ '^[0-9]+(\.[0-9]+)?$'
        AND CAST(cd4_data->>'cd4_result' AS NUMERIC) < 200
    )
)
        THEN uniquepersonuuid END),

        COUNT(DISTINCT CASE
            WHEN uniquepersonuuid IS NOT NULL
             AND gender='Male'
             AND age_years >= 15
             AND LOWER(currentstatus)='active restart'
             AND (
    who_staging_id IN ('121','122')
    OR (
        cd4_data->>'cd4_result' ~ '^[0-9]+(\.[0-9]+)?$'
        AND CAST(cd4_data->>'cd4_result' AS NUMERIC) < 200
    )
)
        THEN uniquepersonuuid END),

        COUNT(DISTINCT CASE
            WHEN uniquepersonuuid IS NOT NULL
             AND gender='Female'
             AND age_years >= 15
             AND LOWER(currentstatus)='active restart'
             AND (
    who_staging_id IN ('121','122')
    OR (
        cd4_data->>'cd4_result' ~ '^[0-9]+(\.[0-9]+)?$'
        AND CAST(cd4_data->>'cd4_result' AS NUMERIC) < 200
    )
)
        THEN uniquepersonuuid END),

        COUNT(DISTINCT CASE
            WHEN uniquepersonuuid IS NOT NULL
             AND LOWER(currentstatus)='active restart'
             AND (
    who_staging_id IN ('121','122')
    OR (
        cd4_data->>'cd4_result' ~ '^[0-9]+(\.[0-9]+)?$'
        AND CAST(cd4_data->>'cd4_result' AS NUMERIC) < 200
    )
)
        THEN uniquepersonuuid END)

    FROM all_records
),
section_art18 AS (

    SELECT
        'ART_18' AS section,
        1 AS row_ord,
        CASE c.category
            WHEN 'NEWLY_ENROLLED'
                THEN 'Newly Enrolled (subset of ART18)'
            WHEN 'UNSUPPRESSED'
                THEN 'Unsuppressed (subset of ART18)'
            WHEN 'ACTIVE_RESTART'
                THEN 'Restarted (subset of ART18)'
        END AS rowLabel,

        c.sort_order,

        kv.ord,
        kv.columnKey,
        kv.value

    FROM art18_categories c

    LEFT JOIN total_plhiv_with_who_clinical_stage_3_and_4_wide w
        ON c.category = w.category

    CROSS JOIN LATERAL (
        VALUES
            (1,'male_lt5',      COALESCE(w.male_lt5,0)),
            (2,'male_514',      COALESCE(w.male_514,0)),
            (3,'male_15plus',   COALESCE(w.male_15plus,0)),
            (4,'female_lt5',    COALESCE(w.female_lt5,0)),
            (5,'female_514',    COALESCE(w.female_514,0)),
            (6,'female_15plus', COALESCE(w.female_15plus,0)),
            (7,'total',         COALESCE(w.total,0))
    ) kv(ord,columnKey,value)
 ),
art19_categories AS (
    SELECT 'NEGATIVE_NEWLY_ENROLLED' AS category, 1 AS sort_order
    UNION ALL
    SELECT 'NEGATIVE_UNSUPPRESSED', 2
    UNION ALL
    SELECT 'NEGATIVE_ACTIVE_RESTART', 3
    UNION ALL
    SELECT 'POSITIVE_NEWLY_ENROLLED', 4
    UNION ALL
    SELECT 'POSITIVE_UNSUPPRESSED', 5
    UNION ALL
    SELECT 'POSITIVE_ACTIVE_RESTART', 6
),
total_plhiv_with_ahd_screened_cryptococcal_wide AS (

    /* ==========================================
       NEGATIVE
    ========================================== */
    SELECT
        'NEGATIVE' AS category,

        COUNT(DISTINCT CASE
            WHEN uniquepersonuuid IS NOT NULL
             AND gender='Male'
             AND age_years BETWEEN 10 AND 14
             AND visit_date BETWEEN :startDate AND :endDate
             AND cryptococcal_screening_status='CRYPTOCOCCAL_SCREENING_STATUS_CR_AG_NEGATIVE'
        THEN uniquepersonuuid END) male_1014,

        COUNT(DISTINCT CASE
            WHEN uniquepersonuuid IS NOT NULL
             AND gender='Female'
             AND age_years BETWEEN 10 AND 14
             AND visit_date BETWEEN :startDate AND :endDate
             AND cryptococcal_screening_status='CRYPTOCOCCAL_SCREENING_STATUS_CR_AG_NEGATIVE'
        THEN uniquepersonuuid END) female_1014,

        COUNT(DISTINCT CASE
            WHEN uniquepersonuuid IS NOT NULL
             AND gender='Male'
             AND age_years >= 15
             AND visit_date BETWEEN :startDate AND :endDate
             AND cryptococcal_screening_status='CRYPTOCOCCAL_SCREENING_STATUS_CR_AG_NEGATIVE'
        THEN uniquepersonuuid END) male_15plus,

        COUNT(DISTINCT CASE
            WHEN uniquepersonuuid IS NOT NULL
             AND gender='Female'
             AND age_years >= 15
             AND visit_date BETWEEN :startDate AND :endDate
             AND cryptococcal_screening_status='CRYPTOCOCCAL_SCREENING_STATUS_CR_AG_NEGATIVE'
        THEN uniquepersonuuid END) female_15plus,

        COUNT(DISTINCT CASE
            WHEN uniquepersonuuid IS NOT NULL
             AND visit_date BETWEEN :startDate AND :endDate
             AND cryptococcal_screening_status='CRYPTOCOCCAL_SCREENING_STATUS_CR_AG_NEGATIVE'
        THEN uniquepersonuuid END) total

    FROM all_records

    UNION ALL

    /* ==========================================
       NEGATIVE_NEWLY_ENROLLED
    ========================================== */
    SELECT
        'NEGATIVE_NEWLY_ENROLLED',

        COUNT(DISTINCT CASE
            WHEN uniquepersonuuid IS NOT NULL
             AND gender='Male'
             AND age_years BETWEEN 10 AND 14
             AND dateenrolled BETWEEN :startDate AND :endDate
             AND visit_date BETWEEN :startDate AND :endDate
             AND cryptococcal_screening_status='CRYPTOCOCCAL_SCREENING_STATUS_CR_AG_NEGATIVE'
        THEN uniquepersonuuid END),

        COUNT(DISTINCT CASE
            WHEN uniquepersonuuid IS NOT NULL
             AND gender='Female'
             AND age_years BETWEEN 10 AND 14
             AND dateenrolled BETWEEN :startDate AND :endDate
             AND visit_date BETWEEN :startDate AND :endDate
             AND cryptococcal_screening_status='CRYPTOCOCCAL_SCREENING_STATUS_CR_AG_NEGATIVE'
        THEN uniquepersonuuid END),

        COUNT(DISTINCT CASE
            WHEN uniquepersonuuid IS NOT NULL
             AND gender='Male'
             AND age_years >= 15
             AND dateenrolled BETWEEN :startDate AND :endDate
             AND visit_date BETWEEN :startDate AND :endDate
             AND cryptococcal_screening_status='CRYPTOCOCCAL_SCREENING_STATUS_CR_AG_NEGATIVE'
        THEN uniquepersonuuid END),

        COUNT(DISTINCT CASE
            WHEN uniquepersonuuid IS NOT NULL
             AND gender='Female'
             AND age_years >= 15
             AND dateenrolled BETWEEN :startDate AND :endDate
             AND visit_date BETWEEN :startDate AND :endDate
             AND cryptococcal_screening_status='CRYPTOCOCCAL_SCREENING_STATUS_CR_AG_NEGATIVE'
        THEN uniquepersonuuid END),

        COUNT(DISTINCT CASE
            WHEN uniquepersonuuid IS NOT NULL
             AND dateenrolled BETWEEN :startDate AND :endDate
             AND visit_date BETWEEN :startDate AND :endDate
             AND cryptococcal_screening_status='CRYPTOCOCCAL_SCREENING_STATUS_CR_AG_NEGATIVE'
        THEN uniquepersonuuid END)

    FROM all_records

    UNION ALL

    /* ==========================================
       NEGATIVE_UNSUPPRESSED
    ========================================== */
    SELECT
        'NEGATIVE_UNSUPPRESSED',

        COUNT(DISTINCT CASE
            WHEN gender='Male'
             AND age_years BETWEEN 10 AND 14
             AND dateenrolled BETWEEN :startDate AND :endDate
             AND cryptococcal_screening_status='CRYPTOCOCCAL_SCREENING_STATUS_CR_AG_NEGATIVE'
             AND (EXTRACT(YEAR FROM AGE(:endDate,artstartdate))*12 +
                  EXTRACT(MONTH FROM AGE(:endDate,artstartdate))) >= 6
             AND currentviralload IS NOT NULL
             AND currentviralload <> 'Failed'
             AND (EXTRACT(YEAR FROM AGE(:endDate,dateofcurrentviralload))*12 +
                  EXTRACT(MONTH FROM AGE(:endDate,dateofcurrentviralload))) < 12
             AND clean_currentviralload > 1000
        THEN uniquepersonuuid END),

        COUNT(DISTINCT CASE
            WHEN gender='Female'
             AND age_years BETWEEN 10 AND 14
             AND dateenrolled BETWEEN :startDate AND :endDate
             AND cryptococcal_screening_status='CRYPTOCOCCAL_SCREENING_STATUS_CR_AG_NEGATIVE'
             AND (EXTRACT(YEAR FROM AGE(:endDate,artstartdate))*12 +
                  EXTRACT(MONTH FROM AGE(:endDate,artstartdate))) >= 6
             AND currentviralload IS NOT NULL
             AND currentviralload <> 'Failed'
             AND (EXTRACT(YEAR FROM AGE(:endDate,dateofcurrentviralload))*12 +
                  EXTRACT(MONTH FROM AGE(:endDate,dateofcurrentviralload))) < 12
             AND clean_currentviralload > 1000
        THEN uniquepersonuuid END),

        COUNT(DISTINCT CASE
            WHEN gender='Male'
             AND age_years >= 15
             AND cryptococcal_screening_status='CRYPTOCOCCAL_SCREENING_STATUS_CR_AG_NEGATIVE'
             AND clean_currentviralload > 1000
        THEN uniquepersonuuid END),

        COUNT(DISTINCT CASE
            WHEN gender='Female'
             AND age_years >= 15
             AND cryptococcal_screening_status='CRYPTOCOCCAL_SCREENING_STATUS_CR_AG_NEGATIVE'
             AND clean_currentviralload > 1000
        THEN uniquepersonuuid END),

        COUNT(DISTINCT CASE
            WHEN cryptococcal_screening_status='CRYPTOCOCCAL_SCREENING_STATUS_CR_AG_NEGATIVE'
             AND clean_currentviralload > 1000
        THEN uniquepersonuuid END)

    FROM all_records

    UNION ALL

    /* ==========================================
       NEGATIVE_ACTIVE_RESTART
    ========================================== */
    SELECT
        'NEGATIVE_ACTIVE_RESTART',

        COUNT(DISTINCT CASE WHEN gender='Male'   AND age_years BETWEEN 10 AND 14 AND LOWER(currentstatus)='active restart' AND cryptococcal_screening_status='CRYPTOCOCCAL_SCREENING_STATUS_CR_AG_NEGATIVE' THEN uniquepersonuuid END),
        COUNT(DISTINCT CASE WHEN gender='Female' AND age_years BETWEEN 10 AND 14 AND LOWER(currentstatus)='active restart' AND cryptococcal_screening_status='CRYPTOCOCCAL_SCREENING_STATUS_CR_AG_NEGATIVE' THEN uniquepersonuuid END),
        COUNT(DISTINCT CASE WHEN gender='Male'   AND age_years >=15 AND LOWER(currentstatus)='active restart' AND cryptococcal_screening_status='CRYPTOCOCCAL_SCREENING_STATUS_CR_AG_NEGATIVE' THEN uniquepersonuuid END),
        COUNT(DISTINCT CASE WHEN gender='Female' AND age_years >=15 AND LOWER(currentstatus)='active restart' AND cryptococcal_screening_status='CRYPTOCOCCAL_SCREENING_STATUS_CR_AG_NEGATIVE' THEN uniquepersonuuid END),
        COUNT(DISTINCT CASE WHEN LOWER(currentstatus)='active restart' AND cryptococcal_screening_status='CRYPTOCOCCAL_SCREENING_STATUS_CR_AG_NEGATIVE' THEN uniquepersonuuid END)

    FROM all_records

    UNION ALL

    /* ==========================================
       POSITIVE
    ========================================== */
    SELECT
        'POSITIVE',

        COUNT(DISTINCT CASE WHEN gender='Male' AND age_years BETWEEN 10 AND 14 AND cryptococcal_screening_status='CRYPTOCOCCAL_SCREENING_STATUS_CR_AG_POSITIVE' THEN uniquepersonuuid END),
        COUNT(DISTINCT CASE WHEN gender='Female' AND age_years BETWEEN 10 AND 14 AND cryptococcal_screening_status='CRYPTOCOCCAL_SCREENING_STATUS_CR_AG_POSITIVE' THEN uniquepersonuuid END),
        COUNT(DISTINCT CASE WHEN gender='Male' AND age_years >=15 AND cryptococcal_screening_status='CRYPTOCOCCAL_SCREENING_STATUS_CR_AG_POSITIVE' THEN uniquepersonuuid END),
        COUNT(DISTINCT CASE WHEN gender='Female' AND age_years >=15 AND cryptococcal_screening_status='CRYPTOCOCCAL_SCREENING_STATUS_CR_AG_POSITIVE' THEN uniquepersonuuid END),
        COUNT(DISTINCT CASE WHEN cryptococcal_screening_status='CRYPTOCOCCAL_SCREENING_STATUS_CR_AG_POSITIVE' THEN uniquepersonuuid END)

    FROM all_records

    UNION ALL

    /* POSITIVE_NEWLY_ENROLLED */
    SELECT
        'POSITIVE_NEWLY_ENROLLED',

        COUNT(DISTINCT CASE WHEN gender='Male' AND age_years BETWEEN 10 AND 14 AND dateenrolled BETWEEN :startDate AND :endDate AND cryptococcal_screening_status='CRYPTOCOCCAL_SCREENING_STATUS_CR_AG_POSITIVE' THEN uniquepersonuuid END),
        COUNT(DISTINCT CASE WHEN gender='Female' AND age_years BETWEEN 10 AND 14 AND dateenrolled BETWEEN :startDate AND :endDate AND cryptococcal_screening_status='CRYPTOCOCCAL_SCREENING_STATUS_CR_AG_POSITIVE' THEN uniquepersonuuid END),
        COUNT(DISTINCT CASE WHEN gender='Male' AND age_years >=15 AND dateenrolled BETWEEN :startDate AND :endDate AND cryptococcal_screening_status='CRYPTOCOCCAL_SCREENING_STATUS_CR_AG_POSITIVE' THEN uniquepersonuuid END),
        COUNT(DISTINCT CASE WHEN gender='Female' AND age_years >=15 AND dateenrolled BETWEEN :startDate AND :endDate AND cryptococcal_screening_status='CRYPTOCOCCAL_SCREENING_STATUS_CR_AG_POSITIVE' THEN uniquepersonuuid END),
        COUNT(DISTINCT CASE WHEN dateenrolled BETWEEN :startDate AND :endDate AND cryptococcal_screening_status='CRYPTOCOCCAL_SCREENING_STATUS_CR_AG_POSITIVE' THEN uniquepersonuuid END)

    FROM all_records

    UNION ALL

/* ==========================================
   POSITIVE_UNSUPPRESSED
========================================== */
SELECT
    'POSITIVE_UNSUPPRESSED',

    COUNT(DISTINCT CASE
        WHEN uniquepersonuuid IS NOT NULL
         AND gender = 'Male'
         AND age_years BETWEEN 10 AND 14
         AND dateenrolled BETWEEN :startDate AND :endDate
         AND visit_date BETWEEN :startDate AND :endDate
         AND cryptococcal_screening_status =
             'CRYPTOCOCCAL_SCREENING_STATUS_CR_AG_POSITIVE'
         AND (
                EXTRACT(YEAR FROM AGE(:endDate, artstartdate)) * 12
              + EXTRACT(MONTH FROM AGE(:endDate, artstartdate))
             ) >= 6
         AND currentviralload IS NOT NULL
         AND currentviralload <> 'Failed'
         AND (
                EXTRACT(YEAR FROM AGE(:endDate, dateofcurrentviralload)) * 12
              + EXTRACT(MONTH FROM AGE(:endDate, dateofcurrentviralload))
             ) < 12
         AND clean_currentviralload > 1000
    THEN uniquepersonuuid END),

    COUNT(DISTINCT CASE
        WHEN uniquepersonuuid IS NOT NULL
         AND gender = 'Female'
         AND age_years BETWEEN 10 AND 14
         AND dateenrolled BETWEEN :startDate AND :endDate
         AND visit_date BETWEEN :startDate AND :endDate
         AND cryptococcal_screening_status =
             'CRYPTOCOCCAL_SCREENING_STATUS_CR_AG_POSITIVE'
         AND (
                EXTRACT(YEAR FROM AGE(:endDate, artstartdate)) * 12
              + EXTRACT(MONTH FROM AGE(:endDate, artstartdate))
             ) >= 6
         AND currentviralload IS NOT NULL
         AND currentviralload <> 'Failed'
         AND (
                EXTRACT(YEAR FROM AGE(:endDate, dateofcurrentviralload)) * 12
              + EXTRACT(MONTH FROM AGE(:endDate, dateofcurrentviralload))
             ) < 12
         AND clean_currentviralload > 1000
    THEN uniquepersonuuid END),

    COUNT(DISTINCT CASE
        WHEN uniquepersonuuid IS NOT NULL
         AND gender = 'Male'
         AND age_years >= 15
         AND dateenrolled BETWEEN :startDate AND :endDate
         AND visit_date BETWEEN :startDate AND :endDate
         AND cryptococcal_screening_status =
             'CRYPTOCOCCAL_SCREENING_STATUS_CR_AG_POSITIVE'
         AND (
                EXTRACT(YEAR FROM AGE(:endDate, artstartdate)) * 12
              + EXTRACT(MONTH FROM AGE(:endDate, artstartdate))
             ) >= 6
         AND currentviralload IS NOT NULL
         AND currentviralload <> 'Failed'
         AND (
                EXTRACT(YEAR FROM AGE(:endDate, dateofcurrentviralload)) * 12
              + EXTRACT(MONTH FROM AGE(:endDate, dateofcurrentviralload))
             ) < 12
         AND clean_currentviralload > 1000
    THEN uniquepersonuuid END),

    COUNT(DISTINCT CASE
        WHEN uniquepersonuuid IS NOT NULL
         AND gender = 'Female'
         AND age_years >= 15
         AND dateenrolled BETWEEN :startDate AND :endDate
         AND visit_date BETWEEN :startDate AND :endDate
         AND cryptococcal_screening_status =
             'CRYPTOCOCCAL_SCREENING_STATUS_CR_AG_POSITIVE'
         AND (
                EXTRACT(YEAR FROM AGE(:endDate, artstartdate)) * 12
              + EXTRACT(MONTH FROM AGE(:endDate, artstartdate))
             ) >= 6
         AND currentviralload IS NOT NULL
         AND currentviralload <> 'Failed'
         AND (
                EXTRACT(YEAR FROM AGE(:endDate, dateofcurrentviralload)) * 12
              + EXTRACT(MONTH FROM AGE(:endDate, dateofcurrentviralload))
             ) < 12
         AND clean_currentviralload > 1000
    THEN uniquepersonuuid END),

    COUNT(DISTINCT CASE
        WHEN uniquepersonuuid IS NOT NULL
         AND dateenrolled BETWEEN :startDate AND :endDate
         AND visit_date BETWEEN :startDate AND :endDate
         AND cryptococcal_screening_status =
             'CRYPTOCOCCAL_SCREENING_STATUS_CR_AG_POSITIVE'
         AND (
                EXTRACT(YEAR FROM AGE(:endDate, artstartdate)) * 12
              + EXTRACT(MONTH FROM AGE(:endDate, artstartdate))
             ) >= 6
         AND currentviralload IS NOT NULL
         AND currentviralload <> 'Failed'
         AND (
                EXTRACT(YEAR FROM AGE(:endDate, dateofcurrentviralload)) * 12
              + EXTRACT(MONTH FROM AGE(:endDate, dateofcurrentviralload))
             ) < 12
         AND clean_currentviralload > 1000
    THEN uniquepersonuuid END)

FROM all_records

    UNION ALL

/* ==========================================
   POSITIVE_ACTIVE_RESTART
========================================== */
SELECT
    'POSITIVE_ACTIVE_RESTART',

    COUNT(DISTINCT CASE
        WHEN uniquepersonuuid IS NOT NULL
         AND gender = 'Male'
         AND age_years BETWEEN 10 AND 14
         AND dateenrolled BETWEEN :startDate AND :endDate
         AND visit_date BETWEEN :startDate AND :endDate
         AND LOWER(currentstatus) = 'active restart'
         AND cryptococcal_screening_status =
             'CRYPTOCOCCAL_SCREENING_STATUS_CR_AG_POSITIVE'
    THEN uniquepersonuuid END),

    COUNT(DISTINCT CASE
        WHEN uniquepersonuuid IS NOT NULL
         AND gender = 'Female'
         AND age_years BETWEEN 10 AND 14
         AND dateenrolled BETWEEN :startDate AND :endDate
         AND visit_date BETWEEN :startDate AND :endDate
         AND LOWER(currentstatus) = 'active restart'
         AND cryptococcal_screening_status =
             'CRYPTOCOCCAL_SCREENING_STATUS_CR_AG_POSITIVE'
    THEN uniquepersonuuid END),

    COUNT(DISTINCT CASE
        WHEN uniquepersonuuid IS NOT NULL
         AND gender = 'Male'
         AND age_years >= 15
         AND dateenrolled BETWEEN :startDate AND :endDate
         AND visit_date BETWEEN :startDate AND :endDate
         AND LOWER(currentstatus) = 'active restart'
         AND cryptococcal_screening_status =
             'CRYPTOCOCCAL_SCREENING_STATUS_CR_AG_POSITIVE'
    THEN uniquepersonuuid END),

    COUNT(DISTINCT CASE
        WHEN uniquepersonuuid IS NOT NULL
         AND gender = 'Female'
         AND age_years >= 15
         AND dateenrolled BETWEEN :startDate AND :endDate
         AND visit_date BETWEEN :startDate AND :endDate
         AND LOWER(currentstatus) = 'active restart'
         AND cryptococcal_screening_status =
             'CRYPTOCOCCAL_SCREENING_STATUS_CR_AG_POSITIVE'
    THEN uniquepersonuuid END),

    COUNT(DISTINCT CASE
        WHEN uniquepersonuuid IS NOT NULL
         AND dateenrolled BETWEEN :startDate AND :endDate
         AND visit_date BETWEEN :startDate AND :endDate
         AND LOWER(currentstatus) = 'active restart'
         AND cryptococcal_screening_status =
             'CRYPTOCOCCAL_SCREENING_STATUS_CR_AG_POSITIVE'
    THEN uniquepersonuuid END)

FROM all_records
),
section_art19 AS (

    SELECT
        'ART_19' AS section,
        1 AS row_ord,

        CASE c.category
            WHEN 'NEGATIVE_NEWLY_ENROLLED'
                THEN 'Newly Enrolled (Serum CrAg Negative)'
            WHEN 'NEGATIVE_UNSUPPRESSED'
                THEN 'Unsuppressed (Serum CrAg Negative)'
            WHEN 'NEGATIVE_ACTIVE_RESTART'
                THEN 'Restarted (Serum CrAg Negative)'
            WHEN 'POSITIVE_NEWLY_ENROLLED'
                THEN 'Newly Enrolled (Serum CrAg Positive)'
            WHEN 'POSITIVE_UNSUPPRESSED'
                THEN 'Unsuppressed (Serum CrAg Positive)'
            WHEN 'POSITIVE_ACTIVE_RESTART'
                THEN 'Restarted (Serum CrAg Positive)'
        END AS rowLabel,

        c.sort_order,

        kv.ord,
        kv.columnKey,
        kv.value

    FROM art19_categories c

    LEFT JOIN total_plhiv_with_ahd_screened_cryptococcal_wide w
        ON c.category = w.category

    CROSS JOIN LATERAL (
        VALUES
            (1,'male_1014',     COALESCE(w.male_1014,0)),
            (2,'male_15plus',   COALESCE(w.male_15plus,0)),
            (3,'female_1014',   COALESCE(w.female_1014,0)),
            (4,'female_15plus', COALESCE(w.female_15plus,0)),
            (5,'total',         COALESCE(w.total,0))
    ) kv(ord,columnKey,value)
),
art21_indicators AS (
    SELECT
        'Number of people living with HIV started on treatment for Cryptococcal Meningitis' AS indicator,
        1 AS sort_order
),

total_plhiv_on_treatment_for_crypto_meningitis_wide AS (

    SELECT

        COUNT(DISTINCT CASE
            WHEN uniquepersonuuid IS NOT NULL
             AND gender = 'Male'
             AND age_years < 5
             AND visit_date BETWEEN :startDate AND :endDate
             AND cryptococcal_screening_status =
                 'CRYPTOCOCCAL_SCREENING_STATUS_COMMENCED_TREATMENT_FOR_CRYPTOCOCCAL_MENINGITIS'
        THEN uniquepersonuuid END) AS male_lt5,

        COUNT(DISTINCT CASE
            WHEN uniquepersonuuid IS NOT NULL
             AND gender = 'Female'
             AND age_years < 5
             AND visit_date BETWEEN :startDate AND :endDate
             AND cryptococcal_screening_status =
                 'CRYPTOCOCCAL_SCREENING_STATUS_COMMENCED_TREATMENT_FOR_CRYPTOCOCCAL_MENINGITIS'
        THEN uniquepersonuuid END) AS female_lt5,

        COUNT(DISTINCT CASE
            WHEN uniquepersonuuid IS NOT NULL
             AND gender = 'Male'
             AND age_years BETWEEN 5 AND 14
             AND visit_date BETWEEN :startDate AND :endDate
             AND cryptococcal_screening_status =
                 'CRYPTOCOCCAL_SCREENING_STATUS_COMMENCED_TREATMENT_FOR_CRYPTOCOCCAL_MENINGITIS'
        THEN uniquepersonuuid END) AS male_514,

        COUNT(DISTINCT CASE
            WHEN uniquepersonuuid IS NOT NULL
             AND gender = 'Female'
             AND age_years BETWEEN 5 AND 14
             AND visit_date BETWEEN :startDate AND :endDate
             AND cryptococcal_screening_status =
                 'CRYPTOCOCCAL_SCREENING_STATUS_COMMENCED_TREATMENT_FOR_CRYPTOCOCCAL_MENINGITIS'
        THEN uniquepersonuuid END) AS female_514,

        COUNT(DISTINCT CASE
            WHEN uniquepersonuuid IS NOT NULL
             AND gender = 'Male'
             AND age_years >= 15
             AND visit_date BETWEEN :startDate AND :endDate
             AND cryptococcal_screening_status =
                 'CRYPTOCOCCAL_SCREENING_STATUS_COMMENCED_TREATMENT_FOR_CRYPTOCOCCAL_MENINGITIS'
        THEN uniquepersonuuid END) AS male_15plus,

        COUNT(DISTINCT CASE
            WHEN uniquepersonuuid IS NOT NULL
             AND gender = 'Female'
             AND age_years >= 15
             AND visit_date BETWEEN :startDate AND :endDate
             AND cryptococcal_screening_status =
                 'CRYPTOCOCCAL_SCREENING_STATUS_COMMENCED_TREATMENT_FOR_CRYPTOCOCCAL_MENINGITIS'
        THEN uniquepersonuuid END) AS female_15plus,

        COUNT(DISTINCT CASE
            WHEN uniquepersonuuid IS NOT NULL
             AND visit_date BETWEEN :startDate AND :endDate
             AND cryptococcal_screening_status =
                 'CRYPTOCOCCAL_SCREENING_STATUS_COMMENCED_TREATMENT_FOR_CRYPTOCOCCAL_MENINGITIS'
        THEN uniquepersonuuid END) AS total

    FROM all_records
),

section_art21 AS (

    SELECT
        'ART_21' AS section,
        1 AS row_ord,
        i.indicator AS rowLabel,
        i.sort_order,

        kv.ord,
        kv.columnKey,
        kv.value

    FROM art21_indicators i

    LEFT JOIN total_plhiv_on_treatment_for_crypto_meningitis_wide w
        ON TRUE

    CROSS JOIN LATERAL (
        VALUES
            (1,'male_lt5',      COALESCE(w.male_lt5,0)),
            (2,'male_514',      COALESCE(w.male_514,0)),
            (3,'male_15plus',   COALESCE(w.male_15plus,0)),
            (4,'female_lt5',    COALESCE(w.female_lt5,0)),
            (5,'female_514',    COALESCE(w.female_514,0)),
            (6,'female_15plus', COALESCE(w.female_15plus,0)),
            (7,'total',         COALESCE(w.total,0))
    ) kv(ord,columnKey,value)
),
art22_categories AS (
    SELECT 'POSITIVE' AS category, 1 AS sort_order
    UNION ALL
    SELECT 'NEGATIVE', 2
    UNION ALL
    SELECT 'LESION', 3
    UNION ALL
    SELECT 'SUSPECTED', 4
),
total_cervical_cancer_wide AS (

    /* =====================================
       POSITIVE
    ===================================== */

    SELECT
        'POSITIVE' AS category,

        COUNT(DISTINCT CASE
            WHEN gender='Female'
             AND age_group='15-19'
             AND currentstatus='Active'
             AND dateOfCervicalCancerScreening BETWEEN :startDate AND :endDate
             AND resultOfCervicalCancerScreening ILIKE '%positive%'
        THEN uniquepersonuuid END) AS age_1519,

        COUNT(DISTINCT CASE
            WHEN gender='Female'
             AND age_group='20-24'
             AND currentstatus='Active'
             AND dateOfCervicalCancerScreening BETWEEN :startDate AND :endDate
             AND resultOfCervicalCancerScreening ILIKE '%positive%'
        THEN uniquepersonuuid END) AS age_2024,

        COUNT(DISTINCT CASE
            WHEN gender='Female'
             AND age_group='25-29'
             AND currentstatus='Active'
             AND dateOfCervicalCancerScreening BETWEEN :startDate AND :endDate
             AND resultOfCervicalCancerScreening ILIKE '%positive%'
        THEN uniquepersonuuid END) AS age_2529,

        COUNT(DISTINCT CASE
            WHEN gender='Female'
             AND age_group='30-34'
             AND currentstatus='Active'
             AND dateOfCervicalCancerScreening BETWEEN :startDate AND :endDate
             AND resultOfCervicalCancerScreening ILIKE '%positive%'
        THEN uniquepersonuuid END) AS age_3034,

        COUNT(DISTINCT CASE
            WHEN gender='Female'
             AND age_group='35-39'
             AND currentstatus='Active'
             AND dateOfCervicalCancerScreening BETWEEN :startDate AND :endDate
             AND resultOfCervicalCancerScreening ILIKE '%positive%'
        THEN uniquepersonuuid END) AS age_3539,

        COUNT(DISTINCT CASE
            WHEN gender='Female'
             AND age_group='40-44'
             AND currentstatus='Active'
             AND dateOfCervicalCancerScreening BETWEEN :startDate AND :endDate
             AND resultOfCervicalCancerScreening ILIKE '%positive%'
        THEN uniquepersonuuid END) AS age_4044,

        COUNT(DISTINCT CASE
            WHEN gender='Female'
             AND age_group='45-49'
             AND currentstatus='Active'
             AND dateOfCervicalCancerScreening BETWEEN :startDate AND :endDate
             AND resultOfCervicalCancerScreening ILIKE '%positive%'
        THEN uniquepersonuuid END) AS age_4549,

        COUNT(DISTINCT CASE
            WHEN gender='Female'
             AND age_group='50+'
             AND currentstatus='Active'
             AND dateOfCervicalCancerScreening BETWEEN :startDate AND :endDate
             AND resultOfCervicalCancerScreening ILIKE '%positive%'
        THEN uniquepersonuuid END) AS age_50plus,

        COUNT(DISTINCT CASE
            WHEN gender='Female'
             AND currentstatus='Active'
             AND dateOfCervicalCancerScreening BETWEEN :startDate AND :endDate
             AND resultOfCervicalCancerScreening ILIKE '%positive%'
        THEN uniquepersonuuid END) AS total

    FROM all_records

    UNION ALL

    /* =====================================
       NEGATIVE
    ===================================== */

    SELECT
        'NEGATIVE',

        COUNT(DISTINCT CASE WHEN gender='Female' AND age_group='15-19' AND currentstatus='Active' AND dateOfCervicalCancerScreening BETWEEN :startDate AND :endDate AND resultOfCervicalCancerScreening ILIKE '%negative%' THEN uniquepersonuuid END),
        COUNT(DISTINCT CASE WHEN gender='Female' AND age_group='20-24' AND currentstatus='Active' AND dateOfCervicalCancerScreening BETWEEN :startDate AND :endDate AND resultOfCervicalCancerScreening ILIKE '%negative%' THEN uniquepersonuuid END),
        COUNT(DISTINCT CASE WHEN gender='Female' AND age_group='25-29' AND currentstatus='Active' AND dateOfCervicalCancerScreening BETWEEN :startDate AND :endDate AND resultOfCervicalCancerScreening ILIKE '%negative%' THEN uniquepersonuuid END),
        COUNT(DISTINCT CASE WHEN gender='Female' AND age_group='30-34' AND currentstatus='Active' AND dateOfCervicalCancerScreening BETWEEN :startDate AND :endDate AND resultOfCervicalCancerScreening ILIKE '%negative%' THEN uniquepersonuuid END),
        COUNT(DISTINCT CASE WHEN gender='Female' AND age_group='35-39' AND currentstatus='Active' AND dateOfCervicalCancerScreening BETWEEN :startDate AND :endDate AND resultOfCervicalCancerScreening ILIKE '%negative%' THEN uniquepersonuuid END),
        COUNT(DISTINCT CASE WHEN gender='Female' AND age_group='40-44' AND currentstatus='Active' AND dateOfCervicalCancerScreening BETWEEN :startDate AND :endDate AND resultOfCervicalCancerScreening ILIKE '%negative%' THEN uniquepersonuuid END),
        COUNT(DISTINCT CASE WHEN gender='Female' AND age_group='45-49' AND currentstatus='Active' AND dateOfCervicalCancerScreening BETWEEN :startDate AND :endDate AND resultOfCervicalCancerScreening ILIKE '%negative%' THEN uniquepersonuuid END),
        COUNT(DISTINCT CASE WHEN gender='Female' AND age_group='50+'   AND currentstatus='Active' AND dateOfCervicalCancerScreening BETWEEN :startDate AND :endDate AND resultOfCervicalCancerScreening ILIKE '%negative%' THEN uniquepersonuuid END),

        COUNT(DISTINCT CASE
            WHEN gender='Female'
             AND currentstatus='Active'
             AND dateOfCervicalCancerScreening BETWEEN :startDate AND :endDate
             AND resultOfCervicalCancerScreening ILIKE '%negative%'
        THEN uniquepersonuuid END)

    FROM all_records

    UNION ALL

    /* =====================================
       PRE-CANCEROUS LESION
    ===================================== */

    SELECT
        'LESION',

        COUNT(DISTINCT CASE WHEN gender='Female' AND age_group='15-19' AND currentstatus='Active' AND dateOfCervicalCancerScreening BETWEEN :startDate AND :endDate AND resultOfCervicalCancerScreening ILIKE '%lesion%' THEN uniquepersonuuid END),
        COUNT(DISTINCT CASE WHEN gender='Female' AND age_group='20-24' AND currentstatus='Active' AND dateOfCervicalCancerScreening BETWEEN :startDate AND :endDate AND resultOfCervicalCancerScreening ILIKE '%lesion%' THEN uniquepersonuuid END),
        COUNT(DISTINCT CASE WHEN gender='Female' AND age_group='25-29' AND currentstatus='Active' AND dateOfCervicalCancerScreening BETWEEN :startDate AND :endDate AND resultOfCervicalCancerScreening ILIKE '%lesion%' THEN uniquepersonuuid END),
        COUNT(DISTINCT CASE WHEN gender='Female' AND age_group='30-34' AND currentstatus='Active' AND dateOfCervicalCancerScreening BETWEEN :startDate AND :endDate AND resultOfCervicalCancerScreening ILIKE '%lesion%' THEN uniquepersonuuid END),
        COUNT(DISTINCT CASE WHEN gender='Female' AND age_group='35-39' AND currentstatus='Active' AND dateOfCervicalCancerScreening BETWEEN :startDate AND :endDate AND resultOfCervicalCancerScreening ILIKE '%lesion%' THEN uniquepersonuuid END),
        COUNT(DISTINCT CASE WHEN gender='Female' AND age_group='40-44' AND currentstatus='Active' AND dateOfCervicalCancerScreening BETWEEN :startDate AND :endDate AND resultOfCervicalCancerScreening ILIKE '%lesion%' THEN uniquepersonuuid END),
        COUNT(DISTINCT CASE WHEN gender='Female' AND age_group='45-49' AND currentstatus='Active' AND dateOfCervicalCancerScreening BETWEEN :startDate AND :endDate AND resultOfCervicalCancerScreening ILIKE '%lesion%' THEN uniquepersonuuid END),
        COUNT(DISTINCT CASE WHEN gender='Female' AND age_group='50+'   AND currentstatus='Active' AND dateOfCervicalCancerScreening BETWEEN :startDate AND :endDate AND resultOfCervicalCancerScreening ILIKE '%lesion%' THEN uniquepersonuuid END),

        COUNT(DISTINCT CASE
            WHEN gender='Female'
             AND currentstatus='Active'
             AND dateOfCervicalCancerScreening BETWEEN :startDate AND :endDate
             AND resultOfCervicalCancerScreening ILIKE '%lesion%'
        THEN uniquepersonuuid END)

    FROM all_records

    UNION ALL

    /* =====================================
       SUSPECTED CANCER
    ===================================== */

    SELECT
        'SUSPECTED',

        COUNT(DISTINCT CASE WHEN gender='Female' AND age_group='15-19' AND currentstatus='Active' AND dateOfCervicalCancerScreening BETWEEN :startDate AND :endDate AND resultOfCervicalCancerScreening ILIKE '%SUSPICIOUS_FOR_CANCER%' THEN uniquepersonuuid END),
        COUNT(DISTINCT CASE WHEN gender='Female' AND age_group='20-24' AND currentstatus='Active' AND dateOfCervicalCancerScreening BETWEEN :startDate AND :endDate AND resultOfCervicalCancerScreening ILIKE '%SUSPICIOUS_FOR_CANCER%' THEN uniquepersonuuid END),
        COUNT(DISTINCT CASE WHEN gender='Female' AND age_group='25-29' AND currentstatus='Active' AND dateOfCervicalCancerScreening BETWEEN :startDate AND :endDate AND resultOfCervicalCancerScreening ILIKE '%SUSPICIOUS_FOR_CANCER%' THEN uniquepersonuuid END),
        COUNT(DISTINCT CASE WHEN gender='Female' AND age_group='30-34' AND currentstatus='Active' AND dateOfCervicalCancerScreening BETWEEN :startDate AND :endDate AND resultOfCervicalCancerScreening ILIKE '%SUSPICIOUS_FOR_CANCER%' THEN uniquepersonuuid END),
        COUNT(DISTINCT CASE WHEN gender='Female' AND age_group='35-39' AND currentstatus='Active' AND dateOfCervicalCancerScreening BETWEEN :startDate AND :endDate AND resultOfCervicalCancerScreening ILIKE '%SUSPICIOUS_FOR_CANCER%' THEN uniquepersonuuid END),
        COUNT(DISTINCT CASE WHEN gender='Female' AND age_group='40-44' AND currentstatus='Active' AND dateOfCervicalCancerScreening BETWEEN :startDate AND :endDate AND resultOfCervicalCancerScreening ILIKE '%SUSPICIOUS_FOR_CANCER%' THEN uniquepersonuuid END),
        COUNT(DISTINCT CASE WHEN gender='Female' AND age_group='45-49' AND currentstatus='Active' AND dateOfCervicalCancerScreening BETWEEN :startDate AND :endDate AND resultOfCervicalCancerScreening ILIKE '%SUSPICIOUS_FOR_CANCER%' THEN uniquepersonuuid END),
        COUNT(DISTINCT CASE WHEN gender='Female' AND age_group='50+'   AND currentstatus='Active' AND dateOfCervicalCancerScreening BETWEEN :startDate AND :endDate AND resultOfCervicalCancerScreening ILIKE '%SUSPICIOUS_FOR_CANCER%' THEN uniquepersonuuid END),

        COUNT(DISTINCT CASE
            WHEN gender='Female'
             AND currentstatus='Active'
             AND dateOfCervicalCancerScreening BETWEEN :startDate AND :endDate
             AND resultOfCervicalCancerScreening ILIKE '%SUSPICIOUS_FOR_CANCER%'
        THEN uniquepersonuuid END)

    FROM all_records
),
section_art22 AS (

    SELECT
        'ART_22' AS section,
        1 AS row_ord,

        CASE c.category
            WHEN 'POSITIVE'  THEN 'Positive'
            WHEN 'NEGATIVE'  THEN 'Negative'
            WHEN 'LESION'    THEN 'Pre-cancerous lesions'
            WHEN 'SUSPECTED' THEN 'Suspected Cancer'
        END AS rowLabel,

        c.sort_order,

        kv.ord,
        kv.columnKey,
        kv.value

    FROM art22_categories c

    LEFT JOIN total_cervical_cancer_wide w
        ON c.category = w.category

    CROSS JOIN LATERAL (
        VALUES
            (1,'age_1519',  COALESCE(w.age_1519,0)),
            (2,'age_2024',  COALESCE(w.age_2024,0)),
            (3,'age_2529',  COALESCE(w.age_2529,0)),
            (4,'age_3034',  COALESCE(w.age_3034,0)),
            (5,'age_3539',  COALESCE(w.age_3539,0)),
            (6,'age_4044',  COALESCE(w.age_4044,0)),
            (7,'age_4549',  COALESCE(w.age_4549,0)),
            (8,'age_50plus',COALESCE(w.age_50plus,0)),
            (9,'total',     COALESCE(w.total,0))
    ) kv(ord,columnKey,value)
),
art22_screening_type AS (
    SELECT 'FIRST_TIME' AS screening_type, 1 AS sort_order
    UNION ALL
    SELECT 'RESCREENING', 2
    UNION ALL
    SELECT 'POST_TREATMENT', 3
    UNION ALL
    SELECT 'TOTAL', 4
),
cervical_screening_type_wide AS (

    SELECT
        'FIRST_TIME' AS screening_type,
        COUNT(DISTINCT CASE
            WHEN uniquepersonuuid IS NOT NULL
             AND gender = 'Female'
             AND currentstatus = 'Active'
             AND dateOfCervicalCancerScreening BETWEEN :startDate AND :endDate
             AND cervicalCancerScreeningTypeCode =
                'CERVICAL_CANCER_SCREENING_TYPE_FIRST_TIME_SCREENING'
        THEN uniquepersonuuid END) AS total

    FROM all_records

    UNION ALL

    SELECT
        'RESCREENING',
        COUNT(DISTINCT CASE
            WHEN uniquepersonuuid IS NOT NULL
             AND gender='Female'
             AND currentstatus='Active'
             AND dateOfCervicalCancerScreening BETWEEN :startDate AND :endDate
             AND cervicalCancerScreeningTypeCode =
                'CERVICAL_CANCER_SCREENING_TYPE_FOLLOW-UP_AFTER_PREVIOUS_NEGATIVE_RESULT_OR_SUSPECTED_CANCER'
        THEN uniquepersonuuid END)

    FROM all_records

    UNION ALL

    SELECT
        'POST_TREATMENT',
        COUNT(DISTINCT CASE
            WHEN uniquepersonuuid IS NOT NULL
             AND gender='Female'
             AND currentstatus='Active'
             AND dateOfCervicalCancerScreening BETWEEN :startDate AND :endDate
             AND cervicalCancerScreeningTypeCode =
                'CERVICAL_CANCER_SCREENING_TYPE_POST-TREATMENT_FOLLOW-UP'
        THEN uniquepersonuuid END)

    FROM all_records

    UNION ALL

    SELECT
        'TOTAL',
        COUNT(DISTINCT CASE
            WHEN uniquepersonuuid IS NOT NULL
             AND gender='Female'
             AND currentstatus='Active'
             AND dateOfCervicalCancerScreening BETWEEN :startDate AND :endDate
        THEN uniquepersonuuid END)

    FROM all_records
),
section_art22_screening_type AS (

    SELECT
        'ART_23' AS section,
        2 AS row_ord,
        'Time of Screening' AS rowLabel,
        99 AS sort_order,

        kv.ord,
        kv.columnKey,
        kv.value

    FROM (
    SELECT
        COUNT(DISTINCT CASE
            WHEN uniquepersonuuid IS NOT NULL
             AND gender = 'Female'
             AND currentstatus = 'Active'
             AND dateOfCervicalCancerScreening BETWEEN :startDate AND :endDate
             AND cervicalCancerScreeningTypeCode =
                'CERVICAL_CANCER_SCREENING_TYPE_FIRST_TIME_SCREENING'
        THEN uniquepersonuuid END) AS type_first_time,

        COUNT(DISTINCT CASE
            WHEN uniquepersonuuid IS NOT NULL
             AND gender = 'Female'
             AND currentstatus = 'Active'
             AND dateOfCervicalCancerScreening BETWEEN :startDate AND :endDate
             AND cervicalCancerScreeningTypeCode =
                'CERVICAL_CANCER_SCREENING_TYPE_FOLLOW-UP_AFTER_PREVIOUS_NEGATIVE_RESULT_OR_SUSPECTED_CANCER'
        THEN uniquepersonuuid END) AS type_rescreening,

        COUNT(DISTINCT CASE
            WHEN uniquepersonuuid IS NOT NULL
             AND gender = 'Female'
             AND currentstatus = 'Active'
             AND dateOfCervicalCancerScreening BETWEEN :startDate AND :endDate
             AND cervicalCancerScreeningTypeCode =
                'CERVICAL_CANCER_SCREENING_TYPE_POST-TREATMENT_FOLLOW-UP'
        THEN uniquepersonuuid END) AS type_post_treatment,

        COUNT(DISTINCT CASE
            WHEN uniquepersonuuid IS NOT NULL
             AND gender = 'Female'
             AND currentstatus = 'Active'
             AND dateOfCervicalCancerScreening BETWEEN :startDate AND :endDate
        THEN uniquepersonuuid END) AS total

    FROM all_records
) w

    CROSS JOIN LATERAL (
        VALUES
            (1,'type_first_time',     COALESCE(w.type_first_time,0)),
            (2,'type_rescreening',    COALESCE(w.type_rescreening,0)),
            (3,'type_post_treatment', COALESCE(w.type_post_treatment,0)),
            (4,'total',               COALESCE(w.total,0))
    ) kv(ord,columnKey,value)

),
art23_treatment_types AS (
    SELECT 'CRYO' AS treatment_type, 1 AS sort_order
    UNION ALL
    SELECT 'LEEP', 2
    UNION ALL
    SELECT 'THERMAL', 3
),
total_cervical_cancer_treatment_wide AS (

    /* ====================================
       CRYOTHERAPY
    ==================================== */
    SELECT
        'CRYO' AS treatment_type,

        COUNT(DISTINCT CASE WHEN gender='Female' AND age_group='15-19' AND currentstatus='Active'
             AND dateOfCervicalCancerScreening BETWEEN :startDate AND :endDate
             AND resultOfCervicalCancerScreening ILIKE '%positive%'
             AND cervicalCancerTreatmentScreenedCode='CERVICAL_CANCER_TREATMENT_CRYOTHERAPY'
        THEN uniquepersonuuid END) AS age_1519,

        COUNT(DISTINCT CASE WHEN gender='Female' AND age_group='20-24' AND currentstatus='Active'
             AND dateOfCervicalCancerScreening BETWEEN :startDate AND :endDate
             AND resultOfCervicalCancerScreening ILIKE '%positive%'
             AND cervicalCancerTreatmentScreenedCode='CERVICAL_CANCER_TREATMENT_CRYOTHERAPY'
        THEN uniquepersonuuid END) AS age_2024,

        COUNT(DISTINCT CASE WHEN gender='Female' AND age_group='25-29' AND currentstatus='Active'
             AND dateOfCervicalCancerScreening BETWEEN :startDate AND :endDate
             AND resultOfCervicalCancerScreening ILIKE '%positive%'
             AND cervicalCancerTreatmentScreenedCode='CERVICAL_CANCER_TREATMENT_CRYOTHERAPY'
        THEN uniquepersonuuid END) AS age_2529,

        COUNT(DISTINCT CASE WHEN gender='Female' AND age_group='30-34' AND currentstatus='Active'
             AND dateOfCervicalCancerScreening BETWEEN :startDate AND :endDate
             AND resultOfCervicalCancerScreening ILIKE '%positive%'
             AND cervicalCancerTreatmentScreenedCode='CERVICAL_CANCER_TREATMENT_CRYOTHERAPY'
        THEN uniquepersonuuid END) AS age_3034,

        COUNT(DISTINCT CASE WHEN gender='Female' AND age_group='35-39' AND currentstatus='Active'
             AND dateOfCervicalCancerScreening BETWEEN :startDate AND :endDate
             AND resultOfCervicalCancerScreening ILIKE '%positive%'
             AND cervicalCancerTreatmentScreenedCode='CERVICAL_CANCER_TREATMENT_CRYOTHERAPY'
        THEN uniquepersonuuid END) AS age_3539,

        COUNT(DISTINCT CASE WHEN gender='Female' AND age_group='40-44' AND currentstatus='Active'
             AND dateOfCervicalCancerScreening BETWEEN :startDate AND :endDate
             AND resultOfCervicalCancerScreening ILIKE '%positive%'
             AND cervicalCancerTreatmentScreenedCode='CERVICAL_CANCER_TREATMENT_CRYOTHERAPY'
        THEN uniquepersonuuid END) AS age_4044,

        COUNT(DISTINCT CASE WHEN gender='Female' AND age_group='45-49' AND currentstatus='Active'
             AND dateOfCervicalCancerScreening BETWEEN :startDate AND :endDate
             AND resultOfCervicalCancerScreening ILIKE '%positive%'
             AND cervicalCancerTreatmentScreenedCode='CERVICAL_CANCER_TREATMENT_CRYOTHERAPY'
        THEN uniquepersonuuid END) AS age_4549,

        COUNT(DISTINCT CASE WHEN gender='Female' AND age_group='50+' AND currentstatus='Active'
             AND dateOfCervicalCancerScreening BETWEEN :startDate AND :endDate
             AND resultOfCervicalCancerScreening ILIKE '%positive%'
             AND cervicalCancerTreatmentScreenedCode='CERVICAL_CANCER_TREATMENT_CRYOTHERAPY'
        THEN uniquepersonuuid END) AS age_50plus,

        COUNT(DISTINCT CASE
            WHEN gender='Female'
             AND currentstatus='Active'
             AND dateOfCervicalCancerScreening BETWEEN :startDate AND :endDate
             AND resultOfCervicalCancerScreening ILIKE '%positive%'
             AND cervicalCancerTreatmentScreenedCode='CERVICAL_CANCER_TREATMENT_CRYOTHERAPY'
        THEN uniquepersonuuid END) AS total

    FROM all_records

    UNION ALL

    /* ====================================
       LEEP
    ==================================== */
    SELECT
        'LEEP',

        COUNT(DISTINCT CASE WHEN gender='Female' AND age_group='15-19' AND cervicalCancerTreatmentScreenedCode='CERVICAL_CANCER_TREATMENT_LEEP' THEN uniquepersonuuid END),
        COUNT(DISTINCT CASE WHEN gender='Female' AND age_group='20-24' AND cervicalCancerTreatmentScreenedCode='CERVICAL_CANCER_TREATMENT_LEEP' THEN uniquepersonuuid END),
        COUNT(DISTINCT CASE WHEN gender='Female' AND age_group='25-29' AND cervicalCancerTreatmentScreenedCode='CERVICAL_CANCER_TREATMENT_LEEP' THEN uniquepersonuuid END),
        COUNT(DISTINCT CASE WHEN gender='Female' AND age_group='30-34' AND cervicalCancerTreatmentScreenedCode='CERVICAL_CANCER_TREATMENT_LEEP' THEN uniquepersonuuid END),
        COUNT(DISTINCT CASE WHEN gender='Female' AND age_group='35-39' AND cervicalCancerTreatmentScreenedCode='CERVICAL_CANCER_TREATMENT_LEEP' THEN uniquepersonuuid END),
        COUNT(DISTINCT CASE WHEN gender='Female' AND age_group='40-44' AND cervicalCancerTreatmentScreenedCode='CERVICAL_CANCER_TREATMENT_LEEP' THEN uniquepersonuuid END),
        COUNT(DISTINCT CASE WHEN gender='Female' AND age_group='45-49' AND cervicalCancerTreatmentScreenedCode='CERVICAL_CANCER_TREATMENT_LEEP' THEN uniquepersonuuid END),
        COUNT(DISTINCT CASE WHEN gender='Female' AND age_group='50+' AND cervicalCancerTreatmentScreenedCode='CERVICAL_CANCER_TREATMENT_LEEP' THEN uniquepersonuuid END),

        COUNT(DISTINCT CASE
            WHEN gender='Female'
             AND cervicalCancerTreatmentScreenedCode='CERVICAL_CANCER_TREATMENT_LEEP'
        THEN uniquepersonuuid END)

    FROM all_records

    UNION ALL

    /* ====================================
       THERMAL ABLATION
    ==================================== */
    SELECT
        'THERMAL',

        COUNT(DISTINCT CASE WHEN gender='Female' AND age_group='15-19' AND cervicalCancerTreatmentScreenedCode='CERVICAL_CANCER_TREATMENT__THERMAL_ABLATION' THEN uniquepersonuuid END),
        COUNT(DISTINCT CASE WHEN gender='Female' AND age_group='20-24' AND cervicalCancerTreatmentScreenedCode='CERVICAL_CANCER_TREATMENT__THERMAL_ABLATION' THEN uniquepersonuuid END),
        COUNT(DISTINCT CASE WHEN gender='Female' AND age_group='25-29' AND cervicalCancerTreatmentScreenedCode='CERVICAL_CANCER_TREATMENT__THERMAL_ABLATION' THEN uniquepersonuuid END),
        COUNT(DISTINCT CASE WHEN gender='Female' AND age_group='30-34' AND cervicalCancerTreatmentScreenedCode='CERVICAL_CANCER_TREATMENT__THERMAL_ABLATION' THEN uniquepersonuuid END),
        COUNT(DISTINCT CASE WHEN gender='Female' AND age_group='35-39' AND cervicalCancerTreatmentScreenedCode='CERVICAL_CANCER_TREATMENT__THERMAL_ABLATION' THEN uniquepersonuuid END),
        COUNT(DISTINCT CASE WHEN gender='Female' AND age_group='40-44' AND cervicalCancerTreatmentScreenedCode='CERVICAL_CANCER_TREATMENT__THERMAL_ABLATION' THEN uniquepersonuuid END),
        COUNT(DISTINCT CASE WHEN gender='Female' AND age_group='45-49' AND cervicalCancerTreatmentScreenedCode='CERVICAL_CANCER_TREATMENT__THERMAL_ABLATION' THEN uniquepersonuuid END),
        COUNT(DISTINCT CASE WHEN gender='Female' AND age_group='50+' AND cervicalCancerTreatmentScreenedCode='CERVICAL_CANCER_TREATMENT__THERMAL_ABLATION' THEN uniquepersonuuid END),

        COUNT(DISTINCT CASE
            WHEN gender='Female'
             AND cervicalCancerTreatmentScreenedCode='CERVICAL_CANCER_TREATMENT__THERMAL_ABLATION'
        THEN uniquepersonuuid END)

    FROM all_records
),
section_art23 AS (

    SELECT
        'ART_24' AS section,
        1 AS row_ord,

        CASE t.treatment_type
            WHEN 'CRYO' THEN 'Cryotherapy'
            WHEN 'LEEP' THEN 'LEEP'
            WHEN 'THERMAL' THEN 'Thermal Ablation'
        END AS rowLabel,

        t.sort_order,

        kv.ord,
        kv.columnKey,
        kv.value

    FROM art23_treatment_types t

    LEFT JOIN total_cervical_cancer_treatment_wide w
        ON t.treatment_type = w.treatment_type

    CROSS JOIN LATERAL (
        VALUES
            (1,'age_1519',   COALESCE(w.age_1519,0)),
            (2,'age_2024',   COALESCE(w.age_2024,0)),
            (3,'age_2529',   COALESCE(w.age_2529,0)),
            (4,'age_3034',   COALESCE(w.age_3034,0)),
            (5,'age_3539',   COALESCE(w.age_3539,0)),
            (6,'age_4044',   COALESCE(w.age_4044,0)),
            (7,'age_4549',   COALESCE(w.age_4549,0)),
            (8,'age_50plus', COALESCE(w.age_50plus,0)),
            (9,'total',      COALESCE(w.total,0))
    ) kv(ord,columnKey,value)

)
SELECT
    section, rowLabel, ord, columnKey, value
FROM (
    SELECT section, rowLabel, row_ord, ord, columnKey, value FROM section_art1
    UNION ALL
    SELECT section, rowLabel, row_ord, ord, columnKey, value FROM section_art1_kp
    UNION ALL
    SELECT section, rowLabel, row_ord, ord, columnKey, value FROM section_art2_1st_line
    UNION ALL
    SELECT section, rowLabel, row_ord, ord, columnKey, value FROM section_art2_2nd_line
    UNION ALL
    SELECT section, rowLabel, row_ord, ord, columnKey, value FROM section_art2_3rd_line
    UNION ALL
    SELECT section, rowLabel, row_ord, ord, columnKey, value FROM section_art2_kp
    UNION ALL
    SELECT section, rowLabel, row_ord, ord, columnKey, value FROM section_art2_mmd
    UNION ALL
    SELECT section,rowLabel,row_ord,ord,columnKey,value FROM section_art3
    UNION ALL
    SELECT section,rowLabel,row_ord,ord,columnKey,value FROM section_art3_kp
    UNION ALL
    SELECT section,rowLabel,row_ord,ord,columnKey,value FROM section_art4
    UNION ALL
    SELECT section,rowLabel,row_ord,ord,columnKey,value FROM section_art4_kp
    UNION ALL
    SELECT section,rowLabel,row_ord,ord,columnKey,value FROM section_art5
    UNION ALL
    SELECT section,rowLabel,row_ord,ord,columnKey,value FROM section_art6
    UNION ALL
    SELECT section,rowLabel,row_ord,ord,columnKey,value FROM section_art7
    UNION ALL
    SELECT section, rowLabel,row_ord,ord,columnKey,value FROM section_art8
    UNION ALL
    SELECT section, 'ART 9' AS rowLabel,row_ord,ord,columnKey,value FROM section_art9
    UNION ALL
    SELECT section, 'ART 10' ASrowLabel,row_ord,ord,columnKey,value FROM section_art10
    UNION ALL
    SELECT section, 'ART 11' AS rowLabel,row_ord,ord,columnKey,value FROM section_art11
    UNION ALL
    SELECT section,'ART 12' AS rowLabel,row_ord,ord,columnKey,value FROM section_art12
    UNION ALL
    SELECT section, 'ART 13' AS rowLabel,row_ord,ord,columnKey,value FROM section_art13
    UNION ALL
    SELECT section, rowLabel,row_ord,ord,columnKey,value FROM section_art14
    UNION ALL
    SELECT section, rowLabel,row_ord,ord,columnKey,value FROM section_art15
    UNION ALL
    SELECT section, rowLabel,row_ord,ord,columnKey,value FROM section_art16
    UNION ALL
    SELECT section, rowLabel,row_ord,ord,columnKey,value FROM section_art17
    UNION ALL
    SELECT section, rowLabel,row_ord,ord,columnKey,value FROM section_art18
    UNION ALL
    SELECT section, rowLabel,row_ord,ord,columnKey,value FROM section_art19
    UNION ALL
    SELECT section, rowLabel,row_ord,ord,columnKey,value FROM section_art21
    UNION ALL
    SELECT section, rowLabel,row_ord,ord,columnKey,value FROM section_art22
    UNION ALL
    SELECT section, rowLabel,row_ord,ord,columnKey,value FROM section_art22_screening_type
    UNION ALL
    SELECT section, rowLabel,row_ord,ord,columnKey,value FROM section_art23

    ) x
ORDER BY
    CASE section
    WHEN 'ART_1' THEN 1
    WHEN 'ART_2' THEN 2
    WHEN 'ART_3' THEN 3
    WHEN 'ART_4' THEN 4
    WHEN 'ART_5' THEN 5
    WHEN 'ART_6' THEN 6
    WHEN 'ART_7' THEN 7
    WHEN 'ART_8' THEN 8
    WHEN 'ART_9' THEN 9
    WHEN 'ART_10' THEN 10
    WHEN 'ART_11' THEN 11
    WHEN 'ART_12' THEN 12
    WHEN 'ART_13' THEN 13
    WHEN 'ART_14' THEN 14
    WHEN 'ART_15' THEN 15
    WHEN 'ART_16' THEN 16
    WHEN 'ART_17' THEN 17
    WHEN 'ART_18' THEN 18
    WHEN 'ART_19' THEN 19
    WHEN 'ART_21' THEN 21
    WHEN 'ART_22' THEN 22
    WHEN 'ART_23' THEN 23

END,
    row_ord,
    ord;