package org.lamisplus.modules.report.domain;

import lombok.AllArgsConstructor;
import lombok.Data;
import lombok.NoArgsConstructor;

@Data
@NoArgsConstructor
@AllArgsConstructor
public class HtsMsfProjectionImpl implements HtsMsfProjection {

    private String section;
    private String testResult;
    private String rowLabel;
    private String columnKey;
    private Long value;
}