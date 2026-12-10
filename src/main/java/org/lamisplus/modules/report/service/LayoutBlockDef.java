package org.lamisplus.modules.report.service;

import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Getter;
import lombok.NoArgsConstructor;
import org.lamisplus.modules.report.domain.dto.ColumnGroupDef;

import java.util.List;

@Getter
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class LayoutBlockDef {

    private String title;
    private String rowLabel;
    private List<ColumnGroupDef> columnGroups;
}