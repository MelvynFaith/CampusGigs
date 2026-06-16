package com.campusgigs.dto.request;

import jakarta.validation.constraints.Size;
import java.util.List;

public record UpdateUserRequest(
    @Size(min = 3, max = 50) String username,
    @Size(max = 150) String fullName,
    String bio,
    List<@Size(max = 50) String> skillTags
) {}
