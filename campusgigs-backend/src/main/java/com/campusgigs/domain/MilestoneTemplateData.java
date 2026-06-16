package com.campusgigs.domain;

import com.fasterxml.jackson.annotation.JsonIgnoreProperties;
import java.time.LocalDate;

// ignoreUnknown tolerates legacy jsonb rows that still carry the removed
// "amount" field; without it, loading pre-redesign tasks throws on deserialize.
@JsonIgnoreProperties(ignoreUnknown = true)
public record MilestoneTemplateData(
        String title,
        String description,
        int percentage,
        int orderIndex,
        LocalDate dueDate) {
}
