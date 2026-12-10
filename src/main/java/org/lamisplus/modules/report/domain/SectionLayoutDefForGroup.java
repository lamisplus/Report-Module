package org.lamisplus.modules.report.domain;
import lombok.AllArgsConstructor;
import lombok.Getter;
import lombok.NoArgsConstructor;
import lombok.Setter;
import lombok.experimental.SuperBuilder;
import org.lamisplus.modules.report.domain.dto.SectionLayoutDef;
import org.lamisplus.modules.report.service.LayoutBlockDef;

import java.util.List;

@Getter
@Setter
@NoArgsConstructor
@AllArgsConstructor
@SuperBuilder
public class SectionLayoutDefForGroup extends SectionLayoutDef {

    private List<LayoutBlockDef> blocks;

}