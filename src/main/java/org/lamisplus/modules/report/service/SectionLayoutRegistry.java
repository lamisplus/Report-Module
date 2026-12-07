// SectionLayoutRegistry.java — Java 8 compatible
package org.lamisplus.modules.report.service;

import org.lamisplus.modules.report.domain.dto.SectionLayoutDef;
import org.springframework.stereotype.Component;

import java.util.Map;
import java.util.concurrent.ConcurrentHashMap;

/**
 * Maps ReportSectionDTO#sectionType -> SectionLayoutDef.
 *
 * This class holds NO report-specific knowledge. Each report module
 * registers its own layouts (typically via a @PostConstruct in a small
 * per-report "layouts" component - see HtsSectionLayouts / PrepSectionLayouts
 * for examples). Adding a new report type is a new registrant, not a change
 * here.
 *
 * If a sectionType has no registered layout, callers should fall back to
 * auto-detecting columns from whatever keys appear in that section's row
 * values - so even an unregistered report type renders reasonably, just
 * without curated group headers.
 */
@Component
public class SectionLayoutRegistry {

    private final Map<String, SectionLayoutDef> layouts = new ConcurrentHashMap<>();

    public void register(String sectionType, SectionLayoutDef layout) {
        if (sectionType == null || sectionType.trim().isEmpty()) {
            throw new IllegalArgumentException("sectionType must not be blank");
        }
        if (layout == null) {
            throw new IllegalArgumentException("layout must not be null");
        }
        layouts.put(sectionType.toUpperCase(), layout);
    }

    public void registerAll(Map<String, SectionLayoutDef> toRegister) {
        for (Map.Entry<String, SectionLayoutDef> entry : toRegister.entrySet()) {
            register(entry.getKey(), entry.getValue());
        }
    }

    public SectionLayoutDef find(String sectionType) {
        return sectionType == null ? null : layouts.get(sectionType.toUpperCase());
    }

    public boolean has(String sectionType) {
        return find(sectionType) != null;
    }
}
