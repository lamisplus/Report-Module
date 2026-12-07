// PrepSectionLayouts.java — PrEP's own layouts, same registry, no HTS coupling
package org.lamisplus.modules.report.service;

import lombok.RequiredArgsConstructor;
import org.lamisplus.modules.report.domain.SectionLayoutDefForGroup;
import org.lamisplus.modules.report.domain.dto.SectionLayoutDef;
import org.springframework.stereotype.Component;

import javax.annotation.PostConstruct;
import java.util.Arrays;

import static org.lamisplus.modules.report.service.SectionLayouts.*;

@Component
@RequiredArgsConstructor
public class ArMsfSectionLayouts {

    private final SectionLayoutRegistry registry;
    private final SectionLayoutRegistryForGroup groupRegistry;

    @PostConstruct
    void register() {
        groupRegistry.register("ART_1", art1BreakdownLayout());
        groupRegistry.register("ART_2", art2BreakdownLayout());
        groupRegistry.register("ART_3", art3BreakdownLayout());
        groupRegistry.register("ART_4", art4BreakdownLayout());
        registry.register("ART_5", art5BreakdownLayout(""));
        registry.register("ART_6", art6BreakdownLayout());
        registry.register("ART_7", art7BreakdownLayout());
        registry.register("ART_8", art8BreakdownLayout());
        registry.register("ART_9", art9BreakdownLayout(""));
        registry.register("ART_10", art10BreakdownLayout(""));
        registry.register("ART_11", art11BreakdownLayout(""));
        registry.register("ART_12", art12BreakdownLayout(""));
        registry.register("ART_13", art13BreakdownLayout(""));
        registry.register("ART_14", art14BreakdownLayout(""));
        registry.register("ART_15", art15BreakdownLayout(""));
        registry.register("ART_16", art16BreakdownLayout(""));
        registry.register("ART_17", art17BreakdownLayout(""));
        registry.register("ART_18", art18BreakdownLayout(""));
        registry.register("ART_19", art19BreakdownLayout(""));
//        registry.register("ART_20", art20BreakdownLayout(""));
        registry.register("ART_21", art21BreakdownLayout(""));
        registry.register("ART_22", art22BreakdownLayout(""));
        registry.register("ART_23", art23BreakdownLayout(""));
        registry.register("ART_24", art24BreakdownLayout(""));


    }

    private static SectionLayoutDef art24BreakdownLayout(String rowLabelHeader) {
        return SectionLayoutDef.builder()
                .rowLabelHeader(rowLabelHeader)
                .columnGroups(Arrays.asList(
                        group("Female",
                                col("15-19", "age_1519"),
                                col("20-24", "age_2024"),
                                col("25-29", "age_2529"),
                                col("30-34", "age_3034"),
                                col("35-39", "age_3539"),
                                col("40-44", "age_4044"),
                                col("45-49", "age_4549"),
                                col("50+", "age_50plus")),
                        single("Total", "total")
                ))
                .build();
    }

    private static SectionLayoutDef art23BreakdownLayout(String rowLabelHeader) {
        return SectionLayoutDef.builder()
                .rowLabelHeader(rowLabelHeader)
                .columnGroups(Arrays.asList(
                        group("Female",
                                col("First time", "type_first_time"),
                                col("Re-screening after previous negative", "type_rescreening"),
                                col("Post treatment follow up", "type_post_treatment")),
                        single("Total", "total")
                ))
                .build();
    }

    private static SectionLayoutDef art22BreakdownLayout(String rowLabelHeader) {
        return SectionLayoutDef.builder()
                .rowLabelHeader(rowLabelHeader)
                .columnGroups(Arrays.asList(
                        group("Female",
                                col("15-19", "age_1519"),
                                col("20-24", "age_2024"),
                                col("25-29", "age_2529"),
                                col("30-34", "age_3034"),
                                col("35-39", "age_3539"),
                                col("40-44", "age_4044"),
                                col("45-49", "age_4549"),
                                col("50+", "age_50plus")),
                        single("Total", "total")
                ))
                .build();
    }

    private static SectionLayoutDef art21BreakdownLayout(String rowLabelHeader) {
        return SectionLayoutDef.builder()
                .rowLabelHeader(rowLabelHeader)
                .columnGroups(Arrays.asList(
                        group("Male",
                                col("10-14", "male_1014"),
                                col("15+", "male_15plus")),
                        group("Female",
                                col("10-14", "female_1014"),
                                col("15+", "female_15plus")),
                        single("Total", "total")
                ))
                .build();
    }

    private static SectionLayoutDef art19BreakdownLayout(String rowLabelHeader) {
        return SectionLayoutDef.builder()
                .rowLabelHeader(rowLabelHeader)
                .columnGroups(Arrays.asList(
                        group("Male",
                                col("10-14", "male_1014"),
                                col("15+", "male_15plus")),
                        group("Female",
                                col("10-14", "female_1014"),
                                col("15+", "female_15plus")),
                        single("Total", "total")
                ))
                .build();
    }

    private static SectionLayoutDef art18BreakdownLayout(String rowLabelHeader) {
        return SectionLayoutDef.builder()
                .rowLabelHeader(rowLabelHeader)
                .columnGroups(Arrays.asList(
                        group("Male",
                                col("< 5", "male_lt5"),
                                col("5-14", "male_514"),
                                col("15+", "male_15plus")),
                        group("Female",
                                col("< 5", "female_lt5"),
                                col("5-14", "female_514"),
                                col("15+", "female_15plus")),
                        single("Total", "total")
                ))
                .build();
    }

    private static SectionLayoutDef art17BreakdownLayout(String rowLabelHeader) {
        return SectionLayoutDef.builder()
                .rowLabelHeader(rowLabelHeader)
                .columnGroups(Arrays.asList(
                        group("Male",
                                col("< 5", "male_lt5"),
                                col("5-14", "male_514"),
                                col("15+", "male_15plus")),
                        group("Female",
                                col("< 5", "female_lt5"),
                                col("5-14", "female_514"),
                                col("15+", "female_15plus")),
                        single("Total", "total")
                ))
                .build();
    }
    private static SectionLayoutDef art16BreakdownLayout(String rowLabelHeader) {
        return SectionLayoutDef.builder()
                .rowLabelHeader(rowLabelHeader)
                .columnGroups(Arrays.asList(
                        group("Male",
                                col("< 5", "male_lt5"),
                                col("5-14", "male_514"),
                                col("15+", "male_15plus")),
                        group("Female",
                                col("< 5", "female_lt5"),
                                col("5-14", "female_514"),
                                col("15+", "female_15plus")),
                        single("Total", "total")
                ))
                .build();
    }
    private static SectionLayoutDef art15BreakdownLayout(String rowLabelHeader) {
        return SectionLayoutDef.builder()
                .rowLabelHeader(rowLabelHeader)
                .columnGroups(Arrays.asList(
                        group("Male",
                                col("< 5", "male_lt5"),
                                col("5-14", "male_514"),
                                col("15+", "male_15plus")),
                        group("Female",
                                col("< 5", "female_lt5"),
                                col("5-14", "female_514"),
                                col("15+", "female_15plus")),
                        single("Total", "total")
                ))
                .build();
    }
    private static SectionLayoutDef art14BreakdownLayout(String rowLabelHeader) {
        return SectionLayoutDef.builder()
                .rowLabelHeader(rowLabelHeader)
                .columnGroups(Arrays.asList(
                        group("Male",
                                col("< 5", "male_lt5"),
                                col("5-14", "male_514"),
                                col("15+", "male_15plus")),
                        group("Female",
                                col("< 5", "female_lt5"),
                                col("5-14", "female_514"),
                                col("15+", "female_15plus")),
                        single("Total", "total")
                ))
                .build();
    }
    private static SectionLayoutDef art13BreakdownLayout(String rowLabelHeader) {
        return SectionLayoutDef.builder()
                .rowLabelHeader(rowLabelHeader)
                .columnGroups(Arrays.asList(
                        group("Male",
                                col("< 5", "male_lt5"),
                                col("5-14", "male_514"),
                                col("15+", "male_gt15")),
                        group("Female",
                                col("< 5", "female_lt5"),
                                col("5-14", "female_514"),
                                col("15+", "female_gt15")),
                        single("Total", "total")
                ))
                .build();
    }
    private static SectionLayoutDef art12BreakdownLayout(String rowLabelHeader) {
        return SectionLayoutDef.builder()
                .rowLabelHeader(rowLabelHeader)
                .columnGroups(Arrays.asList(
                        group("Male",
                                col("< 5", "male_lt5"),
                                col("5-14", "male_514"),
                                col("15+", "male_gt15")),
                        group("Female",
                                col("< 5", "female_lt5"),
                                col("5-14", "female_514"),
                                col("15+", "female_gt15")),
                        single("Total", "total")
                ))
                .build();
    }
    private static SectionLayoutDef art11BreakdownLayout(String rowLabelHeader) {
        return SectionLayoutDef.builder()
                .rowLabelHeader(rowLabelHeader)
                .columnGroups(Arrays.asList(
                        group("Male",
                                col("< 5", "male_lt5"),
                                col("5-14", "male_514"),
                                col("15+", "male_gt15")),
                        group("Female",
                                col("< 5", "female_lt5"),
                                col("5-14", "female_514"),
                                col("15+", "female_gt15")),
                        single("Total", "total")
                ))
                .build();
    }
    private static SectionLayoutDef art10BreakdownLayout(String rowLabelHeader) {
        return SectionLayoutDef.builder()
                .rowLabelHeader(rowLabelHeader)
                .columnGroups(Arrays.asList(
                        group("Male",
                                col("< 5", "male_lt5"),
                                col("5-14", "male_514"),
                                col("15+", "male_gt15")),
                        group("Female",
                                col("< 5", "female_lt5"),
                                col("5-14", "female_514"),
                                col("15+", "female_gt15")),
                        single("Total", "total")
                ))
                .build();
    }
    private static SectionLayoutDef art9BreakdownLayout(String rowLabelHeader) {
        return SectionLayoutDef.builder()
                .rowLabelHeader(rowLabelHeader)
                .columnGroups(Arrays.asList(
                        group("Male",
                                col("< 5", "male_lt5"),
                                col("5-14", "male_514"),
                                col("15+", "male_gt15")),
                        group("Female",
                                col("< 5", "female_lt5"),
                                col("5-14", "female_514"),
                                col("15+", "female_gt15")),
                        single("Total", "total")
                ))
                .build();
    }

    private static SectionLayoutDefForGroup art1BreakdownLayout() {

        return SectionLayoutDefForGroup.builder()
                .rowLabelHeader("")
                .blocks(Arrays.asList(

                        LayoutBlockDef.builder()
                                .title("Male")
                                .rowLabel("Male")
                                .columnGroups(Arrays.asList(
                                        single("<1", "male_lt1"),
                                        single("1-4", "male_14"),
                                        single("5-9", "male_59"),
                                        single("10-14", "male_1014"),
                                        single("15-19", "male_1519"),
                                        single("20-24", "male_2024"),
                                        single("25-49", "male_2549"),
                                        single("50+", "male_50plus"),
                                        single("Total", "total_male")
                                ))
                                .build(),


                        LayoutBlockDef.builder()
                                .title("Female")
                                .rowLabel("Female")
                                .columnGroups(Arrays.asList(
                                        single("<1", "female_lt1"),
                                        single("1-4", "female_14"),
                                        single("5-9", "female_59"),
                                        single("10-14", "female_1014"),
                                        single("15-19", "female_1519"),
                                        single("20-24", "female_2024"),
                                        single("25-49", "female_2549"),
                                        single("50+", "female_50plus"),
                                        single("Total", "total_female")
                                ))
                                .build(),

                        LayoutBlockDef.builder()
                                .title("KP Typology")
                                .rowLabel("KP Typology")
                                .columnGroups(Arrays.asList(
                                        single("MSM", "total_kp_msm"),
                                        single("FSW", "total_kp_fsw"),
                                        single("PWID", "total_kp_pwid"),
                                        single("TG", "total_kp_tg"),
                                        single("Persons in Custodial Centers", "total_kp_picc"),
                                        single("Total", "total_kp")
                                ))
                                .build()
                ))
                .build();
    }

    private static SectionLayoutDefForGroup art2BreakdownLayout() {

        return SectionLayoutDefForGroup.builder()
                .rowLabelHeader("")
                .blocks(Arrays.asList(

                        LayoutBlockDef.builder()
                                .title("1st Line Regimen")
                                .rowLabel("Male")
                                .columnGroups(Arrays.asList(
                                        single("<1", "male_lt1"),
                                        single("1-4", "male_14"),
                                        single("5-9", "male_59"),
                                        single("10-14", "male_1014"),
                                        single("15-19", "male_1519"),
                                        single("20-24", "male_2024"),
                                        single("25-49", "male_2549"),
                                        single("50+", "male_50plus"),
                                        single("Total", "total_male")
                                ))
                                .build(),


                        LayoutBlockDef.builder()
                                .title("1st Line Regimen")
                                .rowLabel("Female")
                                .columnGroups(Arrays.asList(
                                        single("<1", "female_lt1"),
                                        single("1-4", "female_14"),
                                        single("5-9", "female_59"),
                                        single("10-14", "female_1014"),
                                        single("15-19", "female_1519"),
                                        single("20-24", "female_2024"),
                                        single("25-49", "female_2549"),
                                        single("50+", "female_50plus"),
                                        single("Total", "total_female")
                                ))
                                .build(),

                        LayoutBlockDef.builder()
                                .title("2nd Line Regimen")
                                .rowLabel("Male")
                                .columnGroups(Arrays.asList(
                                        single("<1", "2male_lt1"),
                                        single("1-4", "2male_14"),
                                        single("5-9", "2male_59"),
                                        single("10-14", "2male_1014"),
                                        single("15-19", "2male_1519"),
                                        single("20-24", "2male_2024"),
                                        single("25-49", "2male_2549"),
                                        single("50+", "2male_50plus"),
                                        single("Total", "2total_male")
                                ))
                                .build(),


                        LayoutBlockDef.builder()
                                .title("2nd Line Regimen")
                                .rowLabel("Female")
                                .columnGroups(Arrays.asList(
                                        single("<1", "2female_lt1"),
                                        single("1-4", "2female_14"),
                                        single("5-9", "2female_59"),
                                        single("10-14", "2female_1014"),
                                        single("15-19", "2female_1519"),
                                        single("20-24", "2female_2024"),
                                        single("25-49", "2female_2549"),
                                        single("50+", "2female_50plus"),
                                        single("Total", "2total_female")
                                ))
                                .build(),

                        LayoutBlockDef.builder()
                                .title("3rd Line Regimen")
                                .rowLabel("Male")
                                .columnGroups(Arrays.asList(
                                        single("<1", "3male_lt1"),
                                        single("1-4", "3male_14"),
                                        single("5-9", "3male_59"),
                                        single("10-14", "3male_1014"),
                                        single("15-19", "3male_1519"),
                                        single("20-24", "3male_2024"),
                                        single("25-49", "3male_2549"),
                                        single("50+", "3male_50plus"),
                                        single("Total", "3total_male")
                                ))
                                .build(),


                        LayoutBlockDef.builder()
                                .title("3rd Line Regimen")
                                .rowLabel("Female")
                                .columnGroups(Arrays.asList(
                                        single("<1", "3female_lt1"),
                                        single("1-4", "3female_14"),
                                        single("5-9", "3female_59"),
                                        single("10-14", "3female_1014"),
                                        single("15-19", "3female_1519"),
                                        single("20-24", "3female_2024"),
                                        single("25-49", "3female_2549"),
                                        single("50+", "3female_50plus"),
                                        single("Total", "3total_female")
                                ))
                                .build(),

                        LayoutBlockDef.builder()
                                .title("KP Typology")
                                .rowLabel("KP Typology")
                                .columnGroups(Arrays.asList(
                                        single("MSM", "total_kp_msm"),
                                        single("FSW", "total_kp_fsw"),
                                        single("PWID", "total_kp_pwid"),
                                        single("TG", "total_kp_tg"),
                                        single("Persons in Custodial Centers", "total_kp_picc"),
                                        single("Total", "total_kp")
                                ))
                                .build(),
                        LayoutBlockDef.builder()
                                .title("")
                                .rowLabel("Multi-Month Dispensing")
                                .columnGroups(Arrays.asList(
                                        single("<3 Months", "total_mmdlt3"),
                                        single("3-5 Months", "total_mmd35"),
                                        single("6+ Months", "total_mmd6plus"),
                                        single("Total", "total")
                                ))
                                .build()
                ))
                .build();
    }

    private static SectionLayoutDefForGroup art3BreakdownLayout() {

        return SectionLayoutDefForGroup.builder()
                .rowLabelHeader("")
                .blocks(Arrays.asList(

                        LayoutBlockDef.builder()
                                .title("Male")
                                .rowLabel("Male")
                                .columnGroups(Arrays.asList(
                                        single("<1", "male_lt1"),
                                        single("1-4", "male_14"),
                                        single("5-9", "male_59"),
                                        single("10-14", "male_1014"),
                                        single("15-19", "male_1519"),
                                        single("20-24", "male_2024"),
                                        single("25-49", "male_2549"),
                                        single("50+", "male_50plus"),
                                        single("Total", "total_male")
                                ))
                                .build(),


                        LayoutBlockDef.builder()
                                .title("Female")
                                .rowLabel("Female")
                                .columnGroups(Arrays.asList(
                                        single("<1", "female_lt1"),
                                        single("1-4", "female_14"),
                                        single("5-9", "female_59"),
                                        single("10-14", "female_1014"),
                                        single("15-19", "female_1519"),
                                        single("20-24", "female_2024"),
                                        single("25-49", "female_2549"),
                                        single("50+", "female_50plus"),
                                        single("Total", "total_female")
                                ))
                                .build(),

                        LayoutBlockDef.builder()
                                .title("KP Typology")
                                .rowLabel("KP Typology")
                                .columnGroups(Arrays.asList(
                                        single("MSM", "total_kp_msm"),
                                        single("FSW", "total_kp_fsw"),
                                        single("PWID", "total_kp_pwid"),
                                        single("TG", "total_kp_tg"),
                                        single("Persons in Custodial Centers", "total_kp_picc"),
                                        single("Total", "total_kp")
                                ))
                                .build()
                ))
                .build();
    }

    private static SectionLayoutDefForGroup art4BreakdownLayout() {

        return SectionLayoutDefForGroup.builder()
                .rowLabelHeader("")
                .blocks(Arrays.asList(

                        LayoutBlockDef.builder()
                                .title("Male")
                                .rowLabel("Male")
                                .columnGroups(Arrays.asList(
                                        single("<1", "male_lt1"),
                                        single("1-4", "male_14"),
                                        single("5-9", "male_59"),
                                        single("10-14", "male_1014"),
                                        single("15-19", "male_1519"),
                                        single("20-24", "male_2024"),
                                        single("25-49", "male_2549"),
                                        single("50+", "male_50plus"),
                                        single("Total", "total_male")
                                ))
                                .build(),


                        LayoutBlockDef.builder()
                                .title("Female")
                                .rowLabel("Female")
                                .columnGroups(Arrays.asList(
                                        single("<1", "female_lt1"),
                                        single("1-4", "female_14"),
                                        single("5-9", "female_59"),
                                        single("10-14", "female_1014"),
                                        single("15-19", "female_1519"),
                                        single("20-24", "female_2024"),
                                        single("25-49", "female_2549"),
                                        single("50+", "female_50plus"),
                                        single("Total", "total_female")
                                ))
                                .build(),

                        LayoutBlockDef.builder()
                                .title("KP Typology")
                                .rowLabel("KP Typology")
                                .columnGroups(Arrays.asList(
                                        single("MSM", "total_kp_msm"),
                                        single("FSW", "total_kp_fsw"),
                                        single("PWID", "total_kp_pwid"),
                                        single("TG", "total_kp_tg"),
                                        single("Persons in Custodial Centers", "total_kp_picc"),
                                        single("Total", "total_kp")
                                ))
                                .build()
                ))
                .build();
    }

//    private static SectionLayoutDefForGroup art5BreakdownLayout() {
//
//        return SectionLayoutDefForGroup.builder()
//                .rowLabelHeader("")
//                .blocks(Arrays.asList(
//
//                        LayoutBlockDef.builder()
//                                .title("")
//                                .rowLabel("Treatment Interruption")
//                                .columnGroups(Arrays.asList(
//                                        single("Stopped treatment", "total_stopped_treatment"),
//                                        single("Lost to follow up", "total_lost_to_followup"),
//                                        single("Dead", "total_dead"),
//                                        single("Total", "total")
//                                ))
//                                .build()
//
//                ))
//                .build();
//    }

    private static SectionLayoutDef art5BreakdownLayout(String rowLabelHeader) {
        return SectionLayoutDef.builder()
                .rowLabelHeader(rowLabelHeader)
                .columnGroups(Arrays.asList(
                        group("Treatment Interruption",
                                col("Stopped treatment", "total_stopped_treatment"),
                                col("Lost to follow up", "total_lost_to_followup"),
                                col("Dead", "total_dead")),
                        single("Total", "total")
                ))
                .build();
    }
    private static SectionLayoutDef art6BreakdownLayout() {
        return SectionLayoutDef.builder()
                .rowLabelHeader("")
                .columnGroups(Arrays.asList(
                        single("Total", "total")
                ))
                .build();
    }

    private static SectionLayoutDef art7BreakdownLayout() {
        return SectionLayoutDef.builder()
                .rowLabelHeader("")
                .columnGroups(Arrays.asList(
                        single("Total", "total")
                ))
                .build();
    }

    private static SectionLayoutDef art8BreakdownLayout() {
        return SectionLayoutDef.builder()
                .rowLabelHeader("")
                .columnGroups(Arrays.asList(
                        single("Total", "total")
                ))
                .build();
    }

}