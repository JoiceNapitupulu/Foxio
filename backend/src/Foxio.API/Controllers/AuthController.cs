using System.Security.Claims;
using Foxio.API.Data;
using Foxio.API.DTOs;
using Foxio.API.Entities;
using Foxio.API.Services;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.RateLimiting;
using Microsoft.EntityFrameworkCore;

namespace Foxio.API.Controllers;

[ApiController]
[Route("api/[controller]")]
public class AuthController : ControllerBase
{
    private readonly FoxioDbContext _context;
    private readonly ITokenService _tokenService;

    public AuthController(FoxioDbContext context, ITokenService tokenService)
    {
        _context = context;
        _tokenService = tokenService;
    }

    [HttpPost("register")]
    [EnableRateLimiting("auth")]
    public async Task<ActionResult<AuthResponse>> Register([FromBody] RegisterRequest request)
    {
        var emailNormalized = request.Email.Trim().ToLowerInvariant();

        if (await _context.Users.AnyAsync(u => u.Email == emailNormalized))
        {
            return BadRequest(new { message = "Email sudah terdaftar." });
        }

        var user = new User
        {
            Email = emailNormalized,
            PasswordHash = BCrypt.Net.BCrypt.HashPassword(request.Password),
            DisplayName = request.DisplayName.Trim(),
            Level = 1,
            TotalPoints = 0,
            CreatedAt = DateTime.UtcNow
        };

        _context.Users.Add(user);
        await _context.SaveChangesAsync();

        var token = _tokenService.GenerateToken(user);

        return Ok(new AuthResponse(
            user.Id,
            user.Email,
            user.DisplayName,
            user.Level,
            user.TotalPoints,
            token,
            user.AvatarData
        ));
    }

    [HttpPost("login")]
    [EnableRateLimiting("auth")]
    public async Task<ActionResult<AuthResponse>> Login([FromBody] LoginRequest request)
    {
        var emailNormalized = request.Email.Trim().ToLowerInvariant();
        var user = await _context.Users.FirstOrDefaultAsync(u => u.Email == emailNormalized);

        if (user == null || !BCrypt.Net.BCrypt.Verify(request.Password, user.PasswordHash))
        {
            return Unauthorized(new { message = "Email atau password salah." });
        }

        var token = _tokenService.GenerateToken(user);

        return Ok(new AuthResponse(
            user.Id,
            user.Email,
            user.DisplayName,
            user.Level,
            user.TotalPoints,
            token,
            user.AvatarData
        ));
    }

    [Authorize]
    [HttpGet("me")]
    public async Task<ActionResult<UserProfileResponse>> GetCurrentUser()
    {
        var userIdStr = User.FindFirstValue(ClaimTypes.NameIdentifier);
        if (string.IsNullOrEmpty(userIdStr) || !Guid.TryParse(userIdStr, out var userId))
        {
            return Unauthorized();
        }

        var user = await _context.Users.FindAsync(userId);
        if (user == null)
        {
            return NotFound(new { message = "User tidak ditemukan." });
        }

        return Ok(new UserProfileResponse(
            user.Id,
            user.Email,
            user.DisplayName,
            user.Level,
            user.TotalPoints,
            user.CreatedAt,
            user.AvatarData
        ));
    }

    [Authorize]
    [HttpPut("profile")]
    public async Task<ActionResult<UserProfileResponse>> UpdateProfile([FromBody] UpdateProfileRequest request)
    {
        var userIdStr = User.FindFirstValue(ClaimTypes.NameIdentifier);
        if (string.IsNullOrEmpty(userIdStr) || !Guid.TryParse(userIdStr, out var userId))
        {
            return Unauthorized();
        }

        var user = await _context.Users.FindAsync(userId);
        if (user == null)
        {
            return NotFound(new { message = "User tidak ditemukan." });
        }

        if (!string.IsNullOrWhiteSpace(request.DisplayName))
        {
            user.DisplayName = request.DisplayName.Trim();
        }

        if (request.ClearAvatar)
        {
            user.AvatarData = null;
        }
        else if (request.AvatarData != null)
        {
            if (request.AvatarData.Length > 700_000)
            {
                return BadRequest(new { message = "Ukuran foto profil terlalu besar." });
            }

            user.AvatarData = string.IsNullOrWhiteSpace(request.AvatarData)
                ? null
                : request.AvatarData.Trim();
        }

        await _context.SaveChangesAsync();

        return Ok(new UserProfileResponse(
            user.Id,
            user.Email,
            user.DisplayName,
            user.Level,
            user.TotalPoints,
            user.CreatedAt,
            user.AvatarData
        ));
    }

    [Authorize]
    [HttpPut("password")]
    [EnableRateLimiting("auth")]
    public async Task<ActionResult<ChangePasswordResponse>> ChangePassword([FromBody] ChangePasswordRequest request)
    {
        var userIdStr = User.FindFirstValue(ClaimTypes.NameIdentifier);
        if (string.IsNullOrEmpty(userIdStr) || !Guid.TryParse(userIdStr, out var userId))
        {
            return Unauthorized();
        }

        var user = await _context.Users.FindAsync(userId);
        if (user == null)
        {
            return NotFound(new { message = "User tidak ditemukan." });
        }

        if (!BCrypt.Net.BCrypt.Verify(request.CurrentPassword, user.PasswordHash))
        {
            return BadRequest(new { message = "Password saat ini salah." });
        }

        if (request.CurrentPassword == request.NewPassword)
        {
            return BadRequest(new { message = "Password baru tidak boleh sama dengan password saat ini." });
        }

        user.PasswordHash = BCrypt.Net.BCrypt.HashPassword(request.NewPassword);
        await _context.SaveChangesAsync();

        var token = _tokenService.GenerateToken(user);
        return Ok(new ChangePasswordResponse("Password berhasil diperbarui.", token));
    }

    [Authorize]
    [HttpGet("export")]
    public async Task<ActionResult<AccountExportResponse>> ExportAccountData()
    {
        var userIdStr = User.FindFirstValue(ClaimTypes.NameIdentifier);
        if (string.IsNullOrEmpty(userIdStr) || !Guid.TryParse(userIdStr, out var userId))
        {
            return Unauthorized();
        }

        var user = await _context.Users.FindAsync(userId);
        if (user == null)
        {
            return NotFound(new { message = "User tidak ditemukan." });
        }

        var todos = await _context.Todos
            .Where(t => t.UserId == userId && !t.IsDeleted)
            .OrderBy(t => t.CreatedAt)
            .Select(t => new ExportTodoDto(
                t.Id,
                t.Title,
                t.Description,
                t.Category,
                t.Priority,
                t.SubTasksJson,
                t.IsCompleted,
                t.Deadline,
                t.CreatedAt,
                t.UpdatedAt
            ))
            .ToListAsync();

        var habits = await _context.Habits
            .Include(h => h.Logs)
            .Where(h => h.UserId == userId && !h.IsDeleted)
            .OrderBy(h => h.CreatedAt)
            .ToListAsync();

        var habitDtos = habits
            .Select(h => new ExportHabitDto(
                h.Id,
                h.Title,
                h.Frequency,
                h.CurrentStreak,
                h.LongestStreak,
                h.CreatedAt,
                h.UpdatedAt,
                h.Logs
                    .Where(l => !l.IsDeleted && l.IsCompleted)
                    .OrderBy(l => l.Date)
                    .Select(l => new ExportHabitLogDto(l.Date, l.IsCompleted))
                    .ToList()
            ))
            .ToList();

        var summary = new ExportSummaryDto(
            todos.Count,
            todos.Count(t => t.IsCompleted),
            habitDtos.Count,
            habitDtos.Count > 0 ? habitDtos.Max(h => h.LongestStreak) : 0
        );

        return Ok(new AccountExportResponse(
            "Foxio",
            "1.0",
            DateTime.UtcNow,
            new ExportProfileDto(
                user.Id,
                user.Email,
                user.DisplayName,
                user.Level,
                user.TotalPoints,
                user.CreatedAt
            ),
            summary,
            todos,
            habitDtos
        ));
    }
}
