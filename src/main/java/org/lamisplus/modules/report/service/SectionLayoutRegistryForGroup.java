package org.lamisplus.modules.report.service;

import org.lamisplus.modules.report.domain.SectionLayoutDefForGroup;
import org.springframework.stereotype.Component;

import java.util.Map;
import java.util.concurrent.ConcurrentHashMap;

@Component
public class SectionLayoutRegistryForGroup {

    private final Map<String, SectionLayoutDefForGroup> layouts =
            new ConcurrentHashMap<>();

    public void register(String sectionType, SectionLayoutDefForGroup layout) {

        if (sectionType == null || sectionType.trim().isEmpty()) {
            throw new IllegalArgumentException("sectionType must not be blank");
        }

        if (layout == null) {
            throw new IllegalArgumentException("layout must not be null");
        }

        layouts.put(sectionType.toUpperCase(), layout);
    }

    public SectionLayoutDefForGroup find(String sectionType) {
        return sectionType == null
                ? null
                : layouts.get(sectionType.toUpperCase());
    }

    public boolean has(String sectionType) {
        return find(sectionType) != null;
    }
}
