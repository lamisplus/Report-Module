// PrEPReportBuilderService.java — delegates to GenericReportBuilderService, PREP_TYPE uncommented
package org.lamisplus.modules.report.service;

import com.fasterxml.jackson.databind.JsonNode;
import lombok.AllArgsConstructor;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.lamisplus.modules.report.domain.HtsMsfProjection;
import org.lamisplus.modules.report.domain.dto.ReportProjectionDTO;
import org.lamisplus.modules.report.domain.dto.ReportSectionDTO;
import org.lamisplus.modules.report.domain.entity.Month;
import org.lamisplus.modules.report.repository.MonthRepository;
import org.lamisplus.modules.report.repository.ReportRepository;
import org.lamisplus.modules.report.utility.BaseInformation;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.io.IOException;
import java.time.LocalDate;
import java.util.Arrays;
import java.util.List;
import java.util.stream.Collectors;

/**
 * Builds the ART Monthly Summary Form. The only report-specific
 * pieces are the title, the SPECS list, and which repository call fetches
 * raw rows_the month lookup / fetch / section-assembly sequence lives in
 * GenericReportBuilderService, shared with HtsReportBuilderService.
 */
@Service
@RequiredArgsConstructor
@Slf4j
public class ArtMsfReportBuilderService {

    private final PrEPMSFService prEPMSFService;
    private static final String REPORT_TITLE = "NATIONAL FACILITY ART MONTHLY SUMMARY FORM";
    private final BaseInformation baseInformation;
    private final MonthRepository monthRepository;
    private final ProjectionRowAssembler assembler;
    private final QuarterService quarterService;

    private static final List<SectionSpec> SPECS = Arrays.asList(
            new SectionSpec(
                    "1. Number of people living with HIV newly started on ART during the month (excludes ART transfer-in)",
                    "ART_1", "ART_1", null),
            new SectionSpec(
                    "2. Number of people living with HIV who are currently receiving ART during the month",
                    "ART_2", "ART_2", null),
            new SectionSpec(
                    "3. Number of people living with HIV on ART for at least 6 months with a viral load test result within the last 12 months",
                    "ART_3", "ART_3", null),
            new SectionSpec(
                    "4. Number of PLHIV on ART (for at least 6 months) who have virologic suppression (≤1000 copies/ml) within the last 12 months",
                    "ART_4", "ART_4", null),
            new SectionSpec(
                    "5. Number of people living with HIV on ART who had treatment interruption by the end of the reporting quarter",
                    "ART_5", "ART_5", null),
            new SectionSpec(
                    "6. Number of people living with HIV who restarted ART during the month",
                    "ART_6", "ART_6", null),
            new SectionSpec(
                    "7. Number of people living with HIV who were transferred out during the month",
                    "ART_7", "ART_7", null),
            new SectionSpec(
                    "8. Number of people living with HIV who were transferred in during the month",
                    "ART_8", "ART_8", null),
            new SectionSpec(
                    "9. Number of people living with HIV on ART (Including PMTCT) who were Clinically Screened for TB in HIV Treatment Settings",
                    "ART_9", "ART_9", null),
            new SectionSpec(
                    "10. Number of people living with HIV on ART with Presumptive TB during the month",
                    "ART_10", "ART_10", null),
            new SectionSpec(
                    "11. Number of people living with HIV on ART with Presumptive TB who were tested for TB during the month",
                    "ART_11", "ART_11", null),
            new SectionSpec(
                    "12. Number of people living with HIV on ART who have Active TB Disease",
                    "ART_12", "ART_12", null),
            new SectionSpec(
                    "13. Number of people living with HIV on ART with active TB disease who initiated TB treatment",
                    "ART_13", "ART_13", null),
            new SectionSpec(
                    "14. Number of people living with HIV on ART who initiated TB preventive treatment (TPT)",
                    "ART_14", "ART_14", null),
            new SectionSpec(
                    "15. Number of people living with HIV on ART who completed a course of TB preventive treatment among those who initiated TPT",
                    "ART_15", "ART_15", null),
            new SectionSpec(
                    "16. Number of people living with HIV currently on ART who had ever received TB preventive treatment (TPT)",
                    "ART_16", "ART_16", null),
            new SectionSpec(
                    "17. Number of people living with HIV newly enrolled during the month",
                    "ART_17", "ART_17", null),
            new SectionSpec(
                    "18. Number of people living with HIV with WHO clinical stages 3 and 4 and/or CD4 <200c/mm3 and children  ≤ 5 years (Advanced HIV Disease)",
                    "ART_18", "ART_18", null),
            new SectionSpec(
                    "19. Number of people living with HIV with AHD screened for serum Cryptococcal Antigen (Serum CrAg)",
                    "ART_19", "ART_19", null),
//            new SectionSpec(
//                    "20. Number of  people living with HIV with AHD and positive CrAg result screened for Cryptococcal meningitis(lumbar puncture)",
//                    "ART_20", "ART_20", null),
            new SectionSpec(
                    "21. Number of people living with HIV started on treatment for Cryptococcal Meningitis",
                    "ART_21", "ART_21", null),
            new SectionSpec(
                    "22. Number of women living with HIV on ART who have been screened for cervical cancer",
                    "ART_22", "ART_22", null),
            new SectionSpec(
                    "22. Time of Screening",
                    "ART_23", "ART_23", null),
            new SectionSpec(
                    "23. Number of women living with HIV on ART who have been screened positive for cervical cancer and eligible for  treatment who received cryotherapy, thermal ablation or LEEP",
                    "ART_24", "ART_24", null)
    );


    @Transactional
    public ReportProjectionDTO build(Long facilityId, String month) throws IOException {

        Month monthSelected = monthRepository.findByMonth(month)
                .orElseThrow(() -> new RuntimeException("Month not found"));

        LocalDate startDate = monthSelected.getStart();
        LocalDate endDate = monthSelected.getEnd();

        LOG.info("ART MSF: passed month range start {} -  end {}", startDate, endDate);

        LocalDate previousQuarterEnd = quarterService.getPreviousQuarter(endDate).getEnd();
        LocalDate previousPreviousQuarterEnd = quarterService.getPreviousQuarter(previousQuarterEnd).getEnd();

        List<HtsMsfProjection> records =
                prEPMSFService.fetchARTMSFReport(
                        facilityId,
                        startDate,
                        endDate,
                        previousQuarterEnd,
                        previousPreviousQuarterEnd);

        if (records.isEmpty()) {
            throw new IllegalArgumentException("No data available for PDF generation.");
        }
        LOG.info("ART MSF: {} raw rows for facility {} / {}", records.size(), facilityId, month);

        return ReportProjectionDTO.builder()
                .reportTitle(REPORT_TITLE)
                .reportingPeriod(startDate.getMonth().name() + " " + startDate.getYear())
                .facilityName(baseInformation.getFacilityName(facilityId))
                .state(baseInformation.getStateName(facilityId))
                .lga(baseInformation.getLocalGovernmentName(facilityId))
                .sections(buildSections(records))
                .build();
    }

    private List<ReportSectionDTO> buildSections(List<HtsMsfProjection> records) {
        return SPECS.stream()
                .map(spec -> assembler.buildSection(
                        spec.title,
                        spec.layoutType,
                        assembler.filter(records, spec.dataSection, spec.testResult)))
                .collect(Collectors.toList());
    }

    @AllArgsConstructor
    private static class SectionSpec {
        final String title;
        final String layoutType;
        final String dataSection;
        final String testResult; // nullable
    }
}