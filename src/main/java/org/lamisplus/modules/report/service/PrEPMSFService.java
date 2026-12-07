package org.lamisplus.modules.report.service;

import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import com.fasterxml.jackson.databind.node.ArrayNode;
import com.fasterxml.jackson.databind.node.ObjectNode;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.lamisplus.modules.report.domain.HtsMsfProjection;
import org.lamisplus.modules.report.domain.HtsMsfProjectionImpl;
import org.springframework.core.io.ClassPathResource;
import org.springframework.jdbc.core.BeanPropertyRowMapper;
import org.springframework.jdbc.core.namedparam.NamedParameterJdbcTemplate;
import org.springframework.stereotype.Service;

import javax.ejb.Local;
import java.io.*;
import java.nio.charset.StandardCharsets;
import java.time.LocalDate;
import java.util.HashMap;
import java.util.List;
import java.util.Map;
import java.util.stream.Collectors;

import static org.apache.kafka.common.requests.DeleteAclsResponse.log;

@Service
@Slf4j
@RequiredArgsConstructor
public class PrEPMSFService {

    private final NamedParameterJdbcTemplate namedJdbcTemplate;

    private String readSqlFromClasspath(String queryPath) throws IOException {
        InputStream inputStream = new ClassPathResource(queryPath).getInputStream();
        try (BufferedReader reader = new BufferedReader(new InputStreamReader(inputStream, StandardCharsets.UTF_8))) {
            StringBuilder sb = new StringBuilder();
            String line;
            while ((line = reader.readLine()) != null) {
                sb.append(line).append("\n");
            }
            return sb.toString();
        }
    }

    public List<HtsMsfProjection> fetchARTMSFReport(Long facilityId,
//                                                                LocalDate startDateForRadet,
                                                                LocalDate startDate,
                                                                LocalDate endDate,
                                                                LocalDate previousQuarterEnd,
                                                                LocalDate previousPreviousQuarterEnd) throws IOException {

        String query = readSqlFromClasspath("artsummary.sql");

        Map<String, Object> params = new HashMap<>();
        params.put("facilityId", facilityId);
//        params.put("startDateForRadet", startDateForRadet);
        params.put("startDate", startDate);
        params.put("endDate", endDate);
        params.put("previousQuarterEnd", previousQuarterEnd);
        params.put("previousPreviousQuarterEnd", previousPreviousQuarterEnd);

        return namedJdbcTemplate.query(
                        query,
                        params,
                        new BeanPropertyRowMapper<>(HtsMsfProjectionImpl.class)
                ).stream()
                .map(r -> (HtsMsfProjection) r)
                .collect(Collectors.toList());
    }

    public JsonNode fetchPrEPMSFReport(Long facilityId, LocalDate startDate, LocalDate endDate) throws IOException {
        String queryPath = "prep_msf_query.sql";

        String query = readSqlFromClasspath(queryPath);

        Map<String, Object> params = new HashMap<>();
        params.put("facilityId", facilityId);
        params.put("startDate", startDate);
        params.put("endDate", endDate);

        log.info("With parameters: facilityId={}, startDate={}, endDate={}", facilityId, startDate, endDate);
        List<Map<String, Object>> result = namedJdbcTemplate.queryForList(query, params);

        ObjectMapper mapper = new ObjectMapper();
        ObjectNode root = mapper.createObjectNode();
        ArrayNode reportArray = mapper.valueToTree(result);

        root.set("prep_msf_query", reportArray);

        return root;
    }
}