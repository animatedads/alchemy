package org.alchemy.wireui.swing;

import java.util.LinkedHashMap;
import java.util.LinkedHashSet;
import java.util.List;
import java.util.Map;
import java.util.Set;

/** Exact positive-list plan emitted by WireUIApplication v0.17. */
record WireSwingObservationPlan(String subscription, String revision, Map<String, Point> points) {
    record Point(String purpose, String evidenceStrength, Set<String> fields) {}

    static WireSwingObservationPlan parse(Map<String, Object> message) {
        String subscription = required(message, "subscription");
        String revision = required(message, "revision");
        if (!(message.get("points") instanceof List<?> rows)) throw new IllegalArgumentException("points");
        Map<String, Point> points = new LinkedHashMap<>();
        for (Object value : rows) {
            if (!(value instanceof Map<?, ?>)) throw new IllegalArgumentException("point");
            Map<String, Object> row = WireValues.map(value);
            String id = required(row, "id");
            String purpose = required(row, "purpose");
            String strength = required(row, "evidenceStrength");
            if (!(row.get("allowedFields") instanceof List<?> fields)) throw new IllegalArgumentException("allowedFields");
            Set<String> allowed = new LinkedHashSet<>();
            for (Object field : fields) {
                if (!(field instanceof String s) || s.isBlank()) throw new IllegalArgumentException("field");
                allowed.add(s);
            }
            if (points.putIfAbsent(id, new Point(purpose, strength, Set.copyOf(allowed))) != null)
                throw new IllegalArgumentException("duplicate point");
        }
        return new WireSwingObservationPlan(subscription, revision, Map.copyOf(points));
    }

    private static String required(Map<String, Object> map, String key) {
        String value = WireValues.text(map, key, "");
        if (value.isBlank()) throw new IllegalArgumentException(key);
        return value;
    }
}
