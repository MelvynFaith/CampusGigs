package com.campusgigs.dto.response;

import com.campusgigs.domain.Role;
import com.campusgigs.domain.User;
import com.campusgigs.domain.enums.RoleName;
import java.math.BigDecimal;
import java.time.Instant;
import java.util.List;
import java.util.Set;
import java.util.UUID;
import java.util.stream.Collectors;

public record UserResponse(
        UUID id,
        String username,
        String email,
        String fullName,
        String bio,
        String profilePictureUrl,
        List<String> skillTags,
        BigDecimal reputationScore,
        int totalCompletedTasks,
        Set<RoleName> roles,
        Instant createdAt) {

    /** What the user sees about themselves. Includes the email. */
    public static UserResponse from(User user) {
        return build(user, user.getEmail());
    }

    /** What everyone else sees. */
    public static UserResponse publicProfile(User user) {
        return build(user, null);
    }

    private static UserResponse build(User user, String email) {
        return new UserResponse(
                user.getId(),
                user.getUsername(),
                email,
                user.getFullName(),
                user.getBio(),
                user.getProfilePictureUrl(),
                user.getSkillTags() == null ? List.of() : user.getSkillTags(),
                user.getReputationScore(),
                user.getTotalCompletedTasks(),
                user.getRoles().stream()
                        .map(Role::getName)
                        .collect(Collectors.toSet()),
                user.getCreatedAt());
    }
}
