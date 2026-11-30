using System.ComponentModel.DataAnnotations;

namespace Foxio.API.DTOs;

public record RegisterRequest(
    [Required][EmailAddress] string Email,
    [Required][MinLength(6)] string Password,
    [Required][MaxLength(100)] string DisplayName
);

public record LoginRequest(
    [Required][EmailAddress] string Email,
    [Required] string Password
);

public record AuthResponse(
    Guid Id,
    string Email,
    string DisplayName,
    int Level,
    int TotalPoints,
    string Token,
    string? AvatarData = null
);

public record UserProfileResponse(
    Guid Id,
    string Email,
    string DisplayName,
    int Level,
    int TotalPoints,
    DateTime CreatedAt,
    string? AvatarData = null
);

public record UpdateProfileRequest(
    [MaxLength(100)] string? DisplayName,
    string? AvatarData,
    bool ClearAvatar = false
);

public record ChangePasswordRequest(
    [Required] string CurrentPassword,
    [Required][MinLength(6)][MaxLength(128)] string NewPassword
);

public record ChangePasswordResponse(
    string Message,
    string Token
);

public record ExportProfileDto(
    Guid Id,
    string Email,
    string DisplayName,
    int Level,
    int TotalPoints,
    DateTime CreatedAt
);

public record ExportSummaryDto(
    int TotalTodos,
    int CompletedTodos,
    int TotalHabits,
    int LongestStreak
);

public record ExportTodoDto(
    Guid Id,
    string Title,
    string? Description,
    string Category,
    string Priority,
    string? SubTasksJson,
    bool IsCompleted,
    DateTime? Deadline,
    DateTime CreatedAt,
    DateTime UpdatedAt
);

public record ExportHabitLogDto(
    DateOnly Date,
    bool IsCompleted
);

public record ExportHabitDto(
    Guid Id,
    string Title,
    string Frequency,
    int CurrentStreak,
    int LongestStreak,
    DateTime CreatedAt,
    DateTime UpdatedAt,
    List<ExportHabitLogDto> Logs
);

public record AccountExportResponse(
    string App,
    string Version,
    DateTime ExportedAt,
    ExportProfileDto Profile,
    ExportSummaryDto Summary,
    List<ExportTodoDto> Todos,
    List<ExportHabitDto> Habits
);
