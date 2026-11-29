using System.ComponentModel.DataAnnotations;

namespace Foxio.API.DTOs;

public record CreateHabitRequest(
    [Required][MaxLength(150)] string Title,
    [Required] string Frequency, // "Daily" or "Weekly"
    Guid? Id = null
);

public record UpdateHabitRequest(
    [Required][MaxLength(150)] string Title,
    [Required] string Frequency
);

public record LogHabitRequest(
    bool? IsCompleted = null
);

public record HabitResponse(
    Guid Id,
    string Title,
    string Frequency,
    int CurrentStreak,
    int LongestStreak,
    bool IsCompletedToday,
    DateTime CreatedAt,
    DateTime UpdatedAt
);

public record LogHabitResponse(
    Guid HabitId,
    DateOnly Date,
    bool IsCompleted,
    int CurrentStreak,
    int LongestStreak,
    int PointsEarned,
    int TotalPoints,
    int Level,
    bool LeveledUp
);
