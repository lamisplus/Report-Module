package org.lamisplus.modules.report.repository.queries;

public class PMTCTReportQuery {

    public static final String PMTCT_REPORT = "WITH pmtctRegister AS (\n" +
            "SELECT DISTINCT ON (patient_uuid)\n" +
            "    patient_uuid,\n" +
            "    date,\n" +
            "    gravida,\n" +
            "    parity, refferedFrom\n" +
            "FROM (\n" +
            "    SELECT patient_uuid, date_of_enrollment AS date, gravida, parity, referred_from_spokes_site AS refferedFrom\n" +
            "    FROM pmtct_anc\n" +
            "    WHERE archived IS FALSE AND facility_id = ?1 AND date_of_enrollment BETWEEN ?2 AND ?3\n" +
            "\n" +
            "    UNION ALL\n" +
            "\n" +
            "    SELECT patient_uuid, pmtct_enrollment_date AS date, gravida, NULL AS parity, NULL AS refferedFrom\n" +
            "    FROM pmtct_enrollment\n" +
            "    WHERE archived IS FALSE AND facility_id = ?1 AND pmtct_enrollment_date BETWEEN ?2 AND ?3\n" +
            ") t\n" +
            "ORDER BY patient_uuid, date DESC\n" +
            "),\n" +
            "htsTest AS (\n" +
            "SELECT facility_id, patient_uuid, date_of_visit dateOfVisit, client_code, bacSetting.display setting, setting entryPoint,\n" +
            "COALESCE(bacFacilitySetting.display, bacCommunitySetting.display) facilitySetting, observation->>'previouslyKnownHivPositive' previouslyKnownHivPositive,\n" +
            "bacTypeOfHiv.display typeOfHivTest,\n" +
            "observation->>'hivEarlyDetect' hivEarlyDetect,\n" +
            "observation->>'hivEarlyDetectViralLoad' hivEarlyDetectViralLoad,\n" +
            "observation->>'finalHivTestResult' finalHivTestResult,\n" +
            "observation->>'knownPositive' knownPositive,\n" +
            "observation->'hbvInfo'->>'testResult' hbTestResult,\n" +
            "observation->'hbvInfo'->>'treatment' hbTreatment,\n" +
            "observation->'syphilisInfo'->>'treatment' syphilisTreatment,\n" +
            "observation->'syphilisInfo'->>'testResult' syphilisTestResult,\n" +
            "bacTbStatus.display tbScreeningStatus,\n" +
            "observation->>'hepatitisC' hepatitisC,\n" +
            "observation->>'tbReferred' tbReferred,\n" +
            "observation->'partnerInfo'->>'testedHiv' partnerTestedHiv,\n" +
            "observation->'partnerInfo'->>'testedSyphilis' partnerTestedSyphilis,\n" +
            "observation->'partnerInfo'->>'testedHbv' partnerTestedHb,\n" +
            "bac.display partnerReferal,\n" +
            "observation->>'testingType' testingType,\n" +
            "observation->>'communityEntryPoint' communityEntryPoint, observation->>'facilitySetting' facilitySettingRaw\n" +
            "FROM (\n" +
            "SELECT facility_id, patient_uuid, date_of_visit, client_code,\n" +
            "setting, observation, ROW_NUMBER() OVER (PARTITION BY patient_uuid ORDER BY date_of_visit DESC) rnnk\n" +
            "FROM hts_encounter WHERE archived IS FALSE AND facility_id = ?1 AND date_of_visit BETWEEN ?2 AND ?3 AND (\n" +
            "        observation->>'testingType' IS NULL\n" +
            "        OR observation->>'testingType' <> 'RETESTING'\n" +
            "      )\n" +
            ")subQ \n" +
            "LEFT JOIN base_application_codeset bac ON bac.code = observation->'partnerInfo'->>'referral'\n" +
            "LEFT JOIN base_application_codeset bacTbStatus ON bacTbStatus.code = observation->>'tbScreeningStatus'\n" +
            "LEFT JOIN base_application_codeset bacTypeOfHiv ON bacTypeOfHiv.code = observation->>'typeOfHivTest'\n" +
            "LEFT JOIN base_application_codeset bacSetting ON bacSetting.code = setting\n" +
            "LEFT JOIN base_application_codeset bacFacilitySetting ON bacFacilitySetting.code = observation->>'facilitySetting'\n" +
            "LEFT JOIN base_application_codeset bacCommunitySetting ON bacCommunitySetting.code = observation->>'communityEntryPoint'\n" +
            "where rnnk =1\n" +
            "),\n" +
            "reTest AS (\n" +
            "SELECT facility_id, patient_uuid, date_of_visit dateOfVisit, client_code, bacSetting.display setting, setting entryPoint,\n" +
            "COALESCE(bacFacilitySetting.display, bacCommunitySetting.display) facilitySetting, observation->>'previouslyKnownHivPositive' previouslyKnownHivPositive,\n" +
            "bacTypeOfHiv.display typeOfHivTest,\n" +
            "observation->>'hivEarlyDetect' hivEarlyDetect,\n" +
            "observation->>'hivEarlyDetectViralLoad' hivEarlyDetectViralLoad,\n" +
            "observation->>'finalHivTestResult' finalHivTestResult,\n" +
            "observation->>'knownPositive' knownPositive,\n" +
            "observation->'hbvInfo'->>'testResult' hbTestResult,\n" +
            "observation->'hbvInfo'->>'treatment' hbTreatment,\n" +
            "observation->'syphilisInfo'->>'treatment' syphilisTreatment,\n" +
            "observation->'syphilisInfo'->>'testResult' syphilisTestResult,\n" +
            "bacTbStatus.display tbScreeningStatus,\n" +
            "observation->>'hepatitisC' hepatitisC,\n" +
            "observation->>'tbReferred' tbReferred,\n" +
            "observation->'partnerInfo'->>'testedHiv' partnerTestedHiv,\n" +
            "observation->'partnerInfo'->>'testedSyphilis' partnerTestedSyphilis,\n" +
            "observation->'partnerInfo'->>'testedHbv' partnerTestedHb,\n" +
            "bac.display partnerReferal,\n" +
            "observation->>'testingType' testingType,\n" +
            "observation->>'communityEntryPoint' communityEntryPoint, observation->>'facilitySetting' facilitySettingRaw\n" +
            "FROM (\n" +
            "SELECT facility_id, patient_uuid, date_of_visit, client_code,\n" +
            "setting, observation, ROW_NUMBER() OVER (PARTITION BY patient_uuid ORDER BY date_of_visit DESC) rnnk\n" +
            "FROM hts_encounter WHERE archived IS FALSE AND facility_id = ?1 AND date_of_visit BETWEEN ?2 AND ?3 AND observation->>'testingType' = 'RETESTING'\n" +
            "AND observation ->> 'facilitySetting' IN ('COMMUNITY_HTS_TEST_SETTING_CONGREGATIONAL_SETTING', 'COMMUNITY_HTS_TEST_SETTING_DELIVERY_HOMES', 'FACILITY_HTS_TEST_SETTING_SPOKE_HEALTH_FACILITY', 'COMMUNITY_HTS_TEST_SETTING_TBA_ORTHODOX', 'COMMUNITY_HTS_TEST_SETTING_TBA_RT-HCW', 'FACILITY_HTS_TEST_SETTING_ANC', 'FACILITY_HTS_TEST_SETTING_L&D', 'FACILITY_HTS_TEST_SETTING_POST_NATAL_WARD_BREASTFEEDING', 'FACILITY_HTS_TEST_SETTING_L&D')\n" +
            ")subQ \n" +
            "LEFT JOIN base_application_codeset bac ON bac.code = observation->'partnerInfo'->>'referral'\n" +
            "LEFT JOIN base_application_codeset bacTbStatus ON bacTbStatus.code = observation->>'tbScreeningStatus'\n" +
            "LEFT JOIN base_application_codeset bacTypeOfHiv ON bacTypeOfHiv.code = observation->>'typeOfHivTest'\n" +
            "LEFT JOIN base_application_codeset bacSetting ON bacSetting.code = setting\n" +
            "LEFT JOIN base_application_codeset bacFacilitySetting ON bacFacilitySetting.code = observation->>'facilitySetting'\n" +
            "LEFT JOIN base_application_codeset bacCommunitySetting ON bacCommunitySetting.code = observation->>'communityEntryPoint'\n" +
            "where rnnk =1\n" +
            "),\n" +
            "bio_data AS (\n" +
            "SELECT DISTINCT ON (p.uuid) p.uuid AS personUuid, p.hospital_number AS hospitalNumber,\n" +
            "CAST(EXTRACT(YEAR FROM AGE(CAST(?3 AS DATE), p.date_of_birth)) AS INTEGER) AS age, INITCAP(p.sex) AS gender,\n" +
            "p.date_of_birth AS dateOfBirth, facility.name AS facilityName, facility_lga.name AS lga, facility_state.name AS state,\n" +
            "boui.code AS datimId, p.first_name AS firstName, p.surname AS surname, p.other_name AS otherName, p.contact_point->'contactPoint'->0->>'value' AS phoneNumber,\n" +
            "p.marital_status->>'display' AS maritalStatus, p.address->'address'->0->>'city' AS address,\n" +
            "p.employment_status->>'display' AS occupation, p.education->>'display' AS educationStatus\n" +
            "FROM patient_person p\n" +
            "INNER JOIN base_organisation_unit facility ON facility.id = p.facility_id\n" +
            "INNER JOIN base_organisation_unit facility_lga ON facility_lga.id = facility.parent_organisation_unit_id\n" +
            "INNER JOIN base_organisation_unit facility_state ON facility_state.id = facility_lga.parent_organisation_unit_id\n" +
            "INNER JOIN base_organisation_unit_identifier boui\n" +
            "ON boui.organisation_unit_id = p.facility_id AND boui.name = 'DATIM_ID'\n" +
            "WHERE p.archived = 0 AND p.facility_id = ?1\n" +
            ")\n" +
            "SELECT bio.state, bio.lga, bio.facilityName, bio.personUuid, bio.hospitalNumber, bio.age, bio.maritalStatus, CASE WHEN rt.dateOfVisit IS NULL OR (hts.dateOfVisit IS NOT NULL AND hts.dateOfVisit >= rt.dateOfVisit) THEN hts.setting ELSE rt.setting END setting,\n" +
            "CASE WHEN rt.dateOfVisit IS NULL OR (hts.dateOfVisit IS NOT NULL AND hts.dateOfVisit >= rt.dateOfVisit) THEN hts.facilitySetting ELSE rt.facilitySetting END facilitySetting, \n" +
            "pr.date, pr.gravida, pr.parity, \n" +
            "CASE WHEN rt.dateOfVisit IS NULL OR (hts.dateOfVisit IS NOT NULL AND hts.dateOfVisit >= rt.dateOfVisit) THEN hts.previouslyKnownHivPositive ELSE rt.previouslyKnownHivPositive END previouslyKnownHivPositive, \n" +
            "CASE WHEN rt.dateOfVisit IS NULL OR (hts.dateOfVisit IS NOT NULL AND hts.dateOfVisit >= rt.dateOfVisit) THEN hts.typeOfHivTest ELSE rt.typeOfHivTest END typeOfHivTest, \n" +
            "CASE WHEN rt.dateOfVisit IS NULL OR (hts.dateOfVisit IS NOT NULL AND hts.dateOfVisit >= rt.dateOfVisit) THEN hts.hivEarlyDetect ELSE rt.hivEarlyDetect END hivEarlyDetect, \n" +
            "CASE WHEN rt.dateOfVisit IS NULL OR (hts.dateOfVisit IS NOT NULL AND hts.dateOfVisit >= rt.dateOfVisit) THEN hts.hivEarlyDetectViralLoad ELSE rt.hivEarlyDetectViralLoad END hivEarlyDetectViralLoad,\n" +
            "hts.dateOfVisit, hts.finalHivTestResult, CASE WHEN rt.dateOfVisit IS NULL OR (hts.dateOfVisit IS NOT NULL AND hts.dateOfVisit >= rt.dateOfVisit) THEN hts.knownPositive ELSE rt.knownPositive END knownPositive, \n" +
            "CASE WHEN rt.dateOfVisit IS NULL OR (hts.dateOfVisit IS NOT NULL AND hts.dateOfVisit >= rt.dateOfVisit) THEN hts.hbTestResult ELSE rt.hbTestResult END hbTestResult, \n" +
            "CASE WHEN rt.dateOfVisit IS NULL OR (hts.dateOfVisit IS NOT NULL AND hts.dateOfVisit >= rt.dateOfVisit) THEN hts.hbTreatment ELSE rt.hbTreatment END hbTreatment, \n" +
            "CASE WHEN hts.hepatitisC IS NOT NULL THEN hts.dateOfVisit ELSE NULL END AS dateTestedForHepatitisC, \n" +
            "CASE WHEN rt.dateOfVisit IS NULL OR (hts.dateOfVisit IS NOT NULL AND hts.dateOfVisit >= rt.dateOfVisit) THEN hts.hepatitisC ELSE rt.hepatitisC END hepatitisC, \n" +
            "CASE WHEN rt.dateOfVisit IS NULL OR (hts.dateOfVisit IS NOT NULL AND hts.dateOfVisit >= rt.dateOfVisit) THEN hts.syphilisTestResult ELSE rt.syphilisTestResult END syphilisTestResult, \n" +
            "CASE WHEN rt.dateOfVisit IS NULL OR (hts.dateOfVisit IS NOT NULL AND hts.dateOfVisit >= rt.dateOfVisit) THEN hts.syphilisTreatment ELSE rt.syphilisTreatment END syphilisTreatment, \n" +
            "rt.dateOfVisit dateOfMaternalRestesting, rt.finalHivTestResult maternalRestesting, \n" +
            "CASE WHEN rt.dateOfVisit IS NULL OR (hts.dateOfVisit IS NOT NULL AND hts.dateOfVisit >= rt.dateOfVisit) THEN hts.tbScreeningStatus ELSE rt.tbScreeningStatus END tbScreeningStatus, \n" +
            "CASE WHEN rt.dateOfVisit IS NULL OR (hts.dateOfVisit IS NOT NULL AND hts.dateOfVisit >= rt.dateOfVisit) THEN hts.tbReferred ELSE rt.tbReferred END tbReferred, \n" +
            "CASE WHEN rt.dateOfVisit IS NULL OR (hts.dateOfVisit IS NOT NULL AND hts.dateOfVisit >= rt.dateOfVisit) THEN hts.partnerTestedHiv ELSE rt.partnerTestedHiv END partnerTestedHiv, \n" +
            "CASE WHEN rt.dateOfVisit IS NULL OR (hts.dateOfVisit IS NOT NULL AND hts.dateOfVisit >= rt.dateOfVisit) THEN hts.partnerTestedSyphilis ELSE rt.partnerTestedSyphilis END partnerTestedSyphilis, \n" +
            "CASE WHEN rt.dateOfVisit IS NULL OR (hts.dateOfVisit IS NOT NULL AND hts.dateOfVisit >= rt.dateOfVisit) THEN hts.partnerTestedHb ELSE rt.partnerTestedHb END partnerTestedHb, \n" +
            "CASE WHEN rt.dateOfVisit IS NULL OR (hts.dateOfVisit IS NOT NULL AND hts.dateOfVisit >= rt.dateOfVisit) THEN hts.partnerReferal ELSE rt.partnerReferal END partnerReferal,\n" +
            "CAST((CASE WHEN (CASE WHEN rt.dateOfVisit IS NULL OR (hts.dateOfVisit IS NOT NULL AND hts.dateOfVisit >= rt.dateOfVisit) THEN (CASE WHEN rt.dateOfVisit IS NULL OR (hts.dateOfVisit IS NOT NULL AND hts.dateOfVisit >= rt.dateOfVisit) THEN hts.entryPoint ELSE rt.entryPoint END) ELSE rt.entryPoint END) = 'HTS_ENTRY_POINT_FACILITY' AND (CASE WHEN rt.dateOfVisit IS NULL OR (hts.dateOfVisit IS NOT NULL AND hts.dateOfVisit >= rt.dateOfVisit) THEN (CASE WHEN rt.dateOfVisit IS NULL OR (hts.dateOfVisit IS NOT NULL AND hts.dateOfVisit >= rt.dateOfVisit) THEN hts.facilitySettingRaw ELSE rt.facilitySettingRaw END) ELSE rt.facilitySettingRaw END) IN ('FACILITY_HTS_TEST_SETTING_ANC', 'FACILITY_HTS_TEST_SETTING_RETESTING', 'FACILITY_HTS_TEST_SETTING_L&D', 'FACILITY_HTS_TEST_SETTING_POST_NATAL_WARD_BREASTFEEDING') THEN ''\n" +
            "WHEN (CASE WHEN rt.dateOfVisit IS NULL OR (hts.dateOfVisit IS NOT NULL AND hts.dateOfVisit >= rt.dateOfVisit) THEN hts.entryPoint ELSE rt.entryPoint END) = 'HTS_ENTRY_POINT_FACILITY' AND (CASE WHEN rt.dateOfVisit IS NULL OR (hts.dateOfVisit IS NOT NULL AND hts.dateOfVisit >= rt.dateOfVisit) THEN hts.facilitySettingRaw ELSE rt.facilitySettingRaw END) = 'FACILITY_HTS_TEST_SETTING_WARD_INPATIENT' THEN 'Inpatient'\n" +
            "WHEN (CASE WHEN rt.dateOfVisit IS NULL OR (hts.dateOfVisit IS NOT NULL AND hts.dateOfVisit >= rt.dateOfVisit) THEN hts.entryPoint ELSE rt.entryPoint END) = 'HTS_ENTRY_POINT_FACILITY' AND (CASE WHEN rt.dateOfVisit IS NULL OR (hts.dateOfVisit IS NOT NULL AND hts.dateOfVisit >= rt.dateOfVisit) THEN hts.facilitySettingRaw ELSE rt.facilitySettingRaw END) = 'FACILITY_HTS_TEST_SETTING_CT' THEN 'CT'\n" +
            "WHEN (CASE WHEN rt.dateOfVisit IS NULL OR (hts.dateOfVisit IS NOT NULL AND hts.dateOfVisit >= rt.dateOfVisit) THEN hts.entryPoint ELSE rt.entryPoint END) = 'HTS_ENTRY_POINT_FACILITY' AND (CASE WHEN rt.dateOfVisit IS NULL OR (hts.dateOfVisit IS NOT NULL AND hts.dateOfVisit >= rt.dateOfVisit) THEN hts.facilitySettingRaw ELSE rt.facilitySettingRaw END) = 'FACILITY_HTS_TEST_SETTING_TB' THEN 'TB'\n" +
            "WHEN (CASE WHEN rt.dateOfVisit IS NULL OR (hts.dateOfVisit IS NOT NULL AND hts.dateOfVisit >= rt.dateOfVisit) THEN hts.entryPoint ELSE rt.entryPoint END) = 'HTS_ENTRY_POINT_FACILITY' AND (CASE WHEN rt.dateOfVisit IS NULL OR (hts.dateOfVisit IS NOT NULL AND hts.dateOfVisit >= rt.dateOfVisit) THEN hts.facilitySettingRaw ELSE rt.facilitySettingRaw END) = 'FACILITY_HTS_TEST_SETTING_FP' THEN 'FP'\n" +
            "WHEN (CASE WHEN rt.dateOfVisit IS NULL OR (hts.dateOfVisit IS NOT NULL AND hts.dateOfVisit >= rt.dateOfVisit) THEN hts.entryPoint ELSE rt.entryPoint END) = 'HTS_ENTRY_POINT_FACILITY' AND (CASE WHEN rt.dateOfVisit IS NULL OR (hts.dateOfVisit IS NOT NULL AND hts.dateOfVisit >= rt.dateOfVisit) THEN hts.facilitySettingRaw ELSE rt.facilitySettingRaw END) = 'FACILITY_HTS_TEST_SETTING_STI' THEN 'STI'\n" +
            "WHEN (CASE WHEN rt.dateOfVisit IS NULL OR (hts.dateOfVisit IS NOT NULL AND hts.dateOfVisit >= rt.dateOfVisit) THEN hts.entryPoint ELSE rt.entryPoint END) = 'HTS_ENTRY_POINT_FACILITY' AND (CASE WHEN rt.dateOfVisit IS NULL OR (hts.dateOfVisit IS NOT NULL AND hts.dateOfVisit >= rt.dateOfVisit) THEN hts.facilitySettingRaw ELSE rt.facilitySettingRaw END) IN ('FACILITY_HTS_TEST_SETTING_SNS', 'FACILITY_HTS_TEST_SETTING_INDEX', 'FACILITY_HTS_TEST_SETTING_EMERGENCY', 'FACILITY_HTS_TEST_SETTING_BLOOD_BANK', 'FACILITY_HTS_TEST_SETTING_PEDIATRIC', 'FACILITY_HTS_TEST_SETTING_MALNUTRITION','FACILITY_HTS_TEST_SETTING_PREP_TESTING', 'FACILITY_HTS_TEST_SETTING_SPOKE_HEALTH_FACILITY', 'FACILITY_HTS_TEST_SETTING_OTHERS_(SPECIFY)')  THEN 'Others'\n" +
            "WHEN (CASE WHEN rt.dateOfVisit IS NULL OR (hts.dateOfVisit IS NOT NULL AND hts.dateOfVisit >= rt.dateOfVisit) THEN hts.entryPoint ELSE rt.entryPoint END) = 'HTS_ENTRY_POINT_FACILITY' AND (CASE WHEN rt.dateOfVisit IS NULL OR (hts.dateOfVisit IS NOT NULL AND hts.dateOfVisit >= rt.dateOfVisit) THEN hts.facilitySettingRaw ELSE rt.facilitySettingRaw END) = 'FACILITY_HTS_TEST_SETTING_STANDALONE_HTS' THEN 'Standalone'\n" +
            "WHEN (CASE WHEN rt.dateOfVisit IS NULL OR (hts.dateOfVisit IS NOT NULL AND hts.dateOfVisit >= rt.dateOfVisit) THEN hts.entryPoint ELSE rt.entryPoint END) = 'HTS_ENTRY_POINT_COMMUNITY' AND (CASE WHEN rt.dateOfVisit IS NULL OR (hts.dateOfVisit IS NOT NULL AND hts.dateOfVisit >= rt.dateOfVisit) THEN hts.facilitySettingRaw ELSE rt.facilitySettingRaw END) IN ('COMMUNITY_HTS_TEST_SETTING_CONGREGATIONAL_SETTING', 'COMMUNITY_HTS_TEST_SETTING_DELIVERY_HOMES','COMMUNITY_HTS_TEST_SETTING_TBA_ORTHODOX', 'COMMUNITY_HTS_TEST_SETTING_TBA_RT-HCW') THEN 'Pregnant Women (Community)'\n" +
            "WHEN (CASE WHEN rt.dateOfVisit IS NULL OR (hts.dateOfVisit IS NOT NULL AND hts.dateOfVisit >= rt.dateOfVisit) THEN hts.entryPoint ELSE rt.entryPoint END) = 'HTS_ENTRY_POINT_COMMUNITY' AND (CASE WHEN rt.dateOfVisit IS NULL OR (hts.dateOfVisit IS NOT NULL AND hts.dateOfVisit >= rt.dateOfVisit) THEN hts.facilitySettingRaw ELSE rt.facilitySettingRaw END) IN ('COMMUNITY_HTS_TEST_SETTING_INDEX', 'COMMUNITY_HTS_TEST_SETTING_OTHERS','COMMUNITY_HTS_TEST_SETTING_SNS', 'COMMUNITY_HTS_TEST_SETTING_CT', 'COMMUNITY_HTS_TEST_SETTING_OVC') THEN 'Others (Community)'\n" +
            "WHEN (CASE WHEN rt.dateOfVisit IS NULL OR (hts.dateOfVisit IS NOT NULL AND hts.dateOfVisit >= rt.dateOfVisit) THEN hts.entryPoint ELSE rt.entryPoint END) = 'HTS_ENTRY_POINT_COMMUNITY' AND (CASE WHEN rt.dateOfVisit IS NULL OR (hts.dateOfVisit IS NOT NULL AND hts.dateOfVisit >= rt.dateOfVisit) THEN hts.facilitySettingRaw ELSE rt.facilitySettingRaw END) IN ('COMMUNITY_HTS_TEST_SETTING_OUTREACH', 'COMMUNITY_HTS_TEST_SETTING_STANDALONE_HTS') THEN 'Outreach (Community)'\n" +
            "END) AS TEXT) AS gonModalities,  \n" +
            "CAST((CASE WHEN (CASE WHEN rt.dateOfVisit IS NULL OR (hts.dateOfVisit IS NOT NULL AND hts.dateOfVisit >= rt.dateOfVisit) THEN hts.entryPoint ELSE rt.entryPoint END) = 'HTS_ENTRY_POINT_FACILITY' AND (CASE WHEN rt.dateOfVisit IS NULL OR (hts.dateOfVisit IS NOT NULL AND hts.dateOfVisit >= rt.dateOfVisit) THEN hts.facilitySettingRaw ELSE rt.facilitySettingRaw END) = 'FACILITY_HTS_TEST_SETTING_ANC' THEN 'PMTCT (ANC1 Only)'\n" +
            "WHEN (CASE WHEN rt.dateOfVisit IS NULL OR (hts.dateOfVisit IS NOT NULL AND hts.dateOfVisit >= rt.dateOfVisit) THEN hts.entryPoint ELSE rt.entryPoint END) = 'HTS_ENTRY_POINT_FACILITY' AND (CASE WHEN rt.dateOfVisit IS NULL OR (hts.dateOfVisit IS NOT NULL AND hts.dateOfVisit >= rt.dateOfVisit) THEN hts.facilitySettingRaw ELSE rt.facilitySettingRaw END) IN ('FACILITY_HTS_TEST_SETTING_RETESTING', 'FACILITY_HTS_TEST_SETTING_L&D' ) THEN 'PMTCT (Post ANC1: Pregnancy/L&D)'\n" +
            "WHEN (CASE WHEN rt.dateOfVisit IS NULL OR (hts.dateOfVisit IS NOT NULL AND hts.dateOfVisit >= rt.dateOfVisit) THEN hts.entryPoint ELSE rt.entryPoint END) = 'HTS_ENTRY_POINT_FACILITY' AND (CASE WHEN rt.dateOfVisit IS NULL OR (hts.dateOfVisit IS NOT NULL AND hts.dateOfVisit >= rt.dateOfVisit) THEN hts.facilitySettingRaw ELSE rt.facilitySettingRaw END) = 'FACILITY_HTS_TEST_SETTING_POST_NATAL_WARD_BREASTFEEDING' THEN 'PMTCT (Post ANC1: Breastfeeding)'\n" +
            "WHEN (CASE WHEN rt.dateOfVisit IS NULL OR (hts.dateOfVisit IS NOT NULL AND hts.dateOfVisit >= rt.dateOfVisit) THEN hts.entryPoint ELSE rt.entryPoint END) = 'HTS_ENTRY_POINT_FACILITY' AND (CASE WHEN rt.dateOfVisit IS NULL OR (hts.dateOfVisit IS NOT NULL AND hts.dateOfVisit >= rt.dateOfVisit) THEN hts.facilitySettingRaw ELSE rt.facilitySettingRaw END) = 'FACILITY_HTS_TEST_SETTING_WARD_INPATIENT' THEN 'Inpatient'\n" +
            "WHEN (CASE WHEN rt.dateOfVisit IS NULL OR (hts.dateOfVisit IS NOT NULL AND hts.dateOfVisit >= rt.dateOfVisit) THEN hts.entryPoint ELSE rt.entryPoint END) = 'HTS_ENTRY_POINT_FACILITY' AND (CASE WHEN rt.dateOfVisit IS NULL OR (hts.dateOfVisit IS NOT NULL AND hts.dateOfVisit >= rt.dateOfVisit) THEN hts.facilitySettingRaw ELSE rt.facilitySettingRaw END) = 'FACILITY_HTS_TEST_SETTING_CT' THEN 'VCT'\n" +
            "WHEN (CASE WHEN rt.dateOfVisit IS NULL OR (hts.dateOfVisit IS NOT NULL AND hts.dateOfVisit >= rt.dateOfVisit) THEN hts.entryPoint ELSE rt.entryPoint END) = 'HTS_ENTRY_POINT_FACILITY' AND (CASE WHEN rt.dateOfVisit IS NULL OR (hts.dateOfVisit IS NOT NULL AND hts.dateOfVisit >= rt.dateOfVisit) THEN hts.facilitySettingRaw ELSE rt.facilitySettingRaw END) = 'FACILITY_HTS_TEST_SETTING_TB' THEN 'TB_STAT/OtherPITC'\n" +
            "WHEN (CASE WHEN rt.dateOfVisit IS NULL OR (hts.dateOfVisit IS NOT NULL AND hts.dateOfVisit >= rt.dateOfVisit) THEN hts.entryPoint ELSE rt.entryPoint END) = 'HTS_ENTRY_POINT_FACILITY' AND (CASE WHEN rt.dateOfVisit IS NULL OR (hts.dateOfVisit IS NOT NULL AND hts.dateOfVisit >= rt.dateOfVisit) THEN hts.facilitySettingRaw ELSE rt.facilitySettingRaw END) IN ('FACILITY_HTS_TEST_SETTING_FP', 'FACILITY_HTS_TEST_SETTING_BLOOD_BANK', 'FACILITY_HTS_TEST_SETTING_STANDALONE_HTS','FACILITY_HTS_TEST_SETTING_OTHERS_(SPECIFY)', 'FACILITY_HTS_TEST_SETTING_OTHERS') THEN 'Other PITC'\n" +
            "WHEN (CASE WHEN rt.dateOfVisit IS NULL OR (hts.dateOfVisit IS NOT NULL AND hts.dateOfVisit >= rt.dateOfVisit) THEN hts.entryPoint ELSE rt.entryPoint END) = 'HTS_ENTRY_POINT_FACILITY' AND (CASE WHEN rt.dateOfVisit IS NULL OR (hts.dateOfVisit IS NOT NULL AND hts.dateOfVisit >= rt.dateOfVisit) THEN hts.facilitySettingRaw ELSE rt.facilitySettingRaw END) ='FACILITY_HTS_TEST_SETTING_STI' THEN 'STI'\n" +
            "WHEN (CASE WHEN rt.dateOfVisit IS NULL OR (hts.dateOfVisit IS NOT NULL AND hts.dateOfVisit >= rt.dateOfVisit) THEN hts.entryPoint ELSE rt.entryPoint END) = 'HTS_ENTRY_POINT_FACILITY' AND (CASE WHEN rt.dateOfVisit IS NULL OR (hts.dateOfVisit IS NOT NULL AND hts.dateOfVisit >= rt.dateOfVisit) THEN hts.facilitySettingRaw ELSE rt.facilitySettingRaw END) ='FACILITY_HTS_TEST_SETTING_SNS' THEN 'SNS'\n" +
            "WHEN (CASE WHEN rt.dateOfVisit IS NULL OR (hts.dateOfVisit IS NOT NULL AND hts.dateOfVisit >= rt.dateOfVisit) THEN hts.entryPoint ELSE rt.entryPoint END) = 'HTS_ENTRY_POINT_FACILITY' AND (CASE WHEN rt.dateOfVisit IS NULL OR (hts.dateOfVisit IS NOT NULL AND hts.dateOfVisit >= rt.dateOfVisit) THEN hts.facilitySettingRaw ELSE rt.facilitySettingRaw END) ='FACILITY_HTS_TEST_SETTING_INDEX' THEN 'Index'\n" +
            "WHEN (CASE WHEN rt.dateOfVisit IS NULL OR (hts.dateOfVisit IS NOT NULL AND hts.dateOfVisit >= rt.dateOfVisit) THEN hts.entryPoint ELSE rt.entryPoint END) = 'HTS_ENTRY_POINT_FACILITY' AND (CASE WHEN rt.dateOfVisit IS NULL OR (hts.dateOfVisit IS NOT NULL AND hts.dateOfVisit >= rt.dateOfVisit) THEN hts.facilitySettingRaw ELSE rt.facilitySettingRaw END) ='FACILITY_HTS_TEST_SETTING_EMERGENCY' THEN 'Emergency'\n" +
            "WHEN (CASE WHEN rt.dateOfVisit IS NULL OR (hts.dateOfVisit IS NOT NULL AND hts.dateOfVisit >= rt.dateOfVisit) THEN hts.entryPoint ELSE rt.entryPoint END) = 'HTS_ENTRY_POINT_FACILITY' AND (CASE WHEN rt.dateOfVisit IS NULL OR (hts.dateOfVisit IS NOT NULL AND hts.dateOfVisit >= rt.dateOfVisit) THEN hts.facilitySettingRaw ELSE rt.facilitySettingRaw END) = 'FACILITY_HTS_TEST_SETTING_PEDIATRIC' THEN 'Pediatric'\n" +
            "WHEN (CASE WHEN rt.dateOfVisit IS NULL OR (hts.dateOfVisit IS NOT NULL AND hts.dateOfVisit >= rt.dateOfVisit) THEN hts.entryPoint ELSE rt.entryPoint END) = 'HTS_ENTRY_POINT_FACILITY' AND (CASE WHEN rt.dateOfVisit IS NULL OR (hts.dateOfVisit IS NOT NULL AND hts.dateOfVisit >= rt.dateOfVisit) THEN hts.facilitySettingRaw ELSE rt.facilitySettingRaw END) = 'FACILITY_HTS_TEST_SETTING_MALNUTRITION' THEN 'Malnutrition'\n" +
            "WHEN (CASE WHEN rt.dateOfVisit IS NULL OR (hts.dateOfVisit IS NOT NULL AND hts.dateOfVisit >= rt.dateOfVisit) THEN hts.entryPoint ELSE rt.entryPoint END) = 'HTS_ENTRY_POINT_FACILITY' AND (CASE WHEN rt.dateOfVisit IS NULL OR (hts.dateOfVisit IS NOT NULL AND hts.dateOfVisit >= rt.dateOfVisit) THEN hts.facilitySettingRaw ELSE rt.facilitySettingRaw END) = 'FACILITY_HTS_TEST_SETTING_PREP_TESTING' THEN 'PrEP_CT HTS'\n" +
            "WHEN (CASE WHEN rt.dateOfVisit IS NULL OR (hts.dateOfVisit IS NOT NULL AND hts.dateOfVisit >= rt.dateOfVisit) THEN hts.entryPoint ELSE rt.entryPoint END) = 'HTS_ENTRY_POINT_FACILITY' AND (CASE WHEN rt.dateOfVisit IS NULL OR (hts.dateOfVisit IS NOT NULL AND hts.dateOfVisit >= rt.dateOfVisit) THEN hts.facilitySettingRaw ELSE rt.facilitySettingRaw END) = 'FACILITY_HTS_TEST_SETTING_SPOKE_HEALTH_FACILITY' THEN 'PMTCT (ANC1 Only)'\n" +
            "WHEN (CASE WHEN rt.dateOfVisit IS NULL OR (hts.dateOfVisit IS NOT NULL AND hts.dateOfVisit >= rt.dateOfVisit) THEN hts.entryPoint ELSE rt.entryPoint END) = 'HTS_ENTRY_POINT_COMMUNITY' AND (CASE WHEN rt.dateOfVisit IS NULL OR (hts.dateOfVisit IS NOT NULL AND hts.dateOfVisit >= rt.dateOfVisit) THEN hts.facilitySettingRaw ELSE rt.facilitySettingRaw END) IN ('COMMUNITY_HTS_TEST_SETTING_CONGREGATIONAL_SETTING', 'COMMUNITY_HTS_TEST_SETTING_DELIVERY_HOMES','COMMUNITY_HTS_TEST_SETTING_TBA_ORTHODOX', 'COMMUNITY_HTS_TEST_SETTING_TBA_RT-HCW') THEN 'PMTCT (ANC1 Only)'\n" +
            "WHEN (CASE WHEN rt.dateOfVisit IS NULL OR (hts.dateOfVisit IS NOT NULL AND hts.dateOfVisit >= rt.dateOfVisit) THEN hts.entryPoint ELSE rt.entryPoint END) = 'HTS_ENTRY_POINT_COMMUNITY' AND (CASE WHEN rt.dateOfVisit IS NULL OR (hts.dateOfVisit IS NOT NULL AND hts.dateOfVisit >= rt.dateOfVisit) THEN hts.facilitySettingRaw ELSE rt.facilitySettingRaw END) = 'COMMUNITY_HTS_TEST_SETTING_INDEX' THEN 'Index'\n" +
            "WHEN (CASE WHEN rt.dateOfVisit IS NULL OR (hts.dateOfVisit IS NOT NULL AND hts.dateOfVisit >= rt.dateOfVisit) THEN hts.entryPoint ELSE rt.entryPoint END) = 'HTS_ENTRY_POINT_COMMUNITY' AND (CASE WHEN rt.dateOfVisit IS NULL OR (hts.dateOfVisit IS NOT NULL AND hts.dateOfVisit >= rt.dateOfVisit) THEN hts.facilitySettingRaw ELSE rt.facilitySettingRaw END) IN ('COMMUNITY_HTS_TEST_SETTING_OTHERS', 'COMMUNITY_HTS_TEST_SETTING_OVC', 'COMMUNITY_HTS_TEST_SETTING_STANDALONE_HTS') THEN 'Other Community Platforms'\n" +
            "WHEN (CASE WHEN rt.dateOfVisit IS NULL OR (hts.dateOfVisit IS NOT NULL AND hts.dateOfVisit >= rt.dateOfVisit) THEN hts.entryPoint ELSE rt.entryPoint END) = 'HTS_ENTRY_POINT_COMMUNITY' AND (CASE WHEN rt.dateOfVisit IS NULL OR (hts.dateOfVisit IS NOT NULL AND hts.dateOfVisit >= rt.dateOfVisit) THEN hts.facilitySettingRaw ELSE rt.facilitySettingRaw END) = 'COMMUNITY_HTS_TEST_SETTING_SNS' THEN 'SNS'\n" +
            "WHEN (CASE WHEN rt.dateOfVisit IS NULL OR (hts.dateOfVisit IS NOT NULL AND hts.dateOfVisit >= rt.dateOfVisit) THEN hts.entryPoint ELSE rt.entryPoint END) = 'HTS_ENTRY_POINT_COMMUNITY' AND (CASE WHEN rt.dateOfVisit IS NULL OR (hts.dateOfVisit IS NOT NULL AND hts.dateOfVisit >= rt.dateOfVisit) THEN hts.facilitySettingRaw ELSE rt.facilitySettingRaw END) = 'COMMUNITY_HTS_TEST_SETTING_CT' THEN 'VCT'\n" +
            "WHEN (CASE WHEN rt.dateOfVisit IS NULL OR (hts.dateOfVisit IS NOT NULL AND hts.dateOfVisit >= rt.dateOfVisit) THEN hts.entryPoint ELSE rt.entryPoint END) = 'HTS_ENTRY_POINT_COMMUNITY' AND (CASE WHEN rt.dateOfVisit IS NULL OR (hts.dateOfVisit IS NOT NULL AND hts.dateOfVisit >= rt.dateOfVisit) THEN hts.facilitySettingRaw ELSE rt.facilitySettingRaw END) = 'COMMUNITY_HTS_TEST_SETTING_OUTREACH' THEN 'Mobile'\n" +
            "END) AS TEXT) AS pepfarModalities, pr.refferedFrom\n" +
            "FROM pmtctRegister pr\n" +
            "LEFT JOIN htsTest hts ON hts.patient_uuid = pr.patient_uuid\n" +
            "LEFT JOIN reTest rt ON rt.patient_uuid = pr.patient_uuid\n" +
            "INNER JOIN bio_data bio ON bio.personUuid = pr.patient_uuid";
}
