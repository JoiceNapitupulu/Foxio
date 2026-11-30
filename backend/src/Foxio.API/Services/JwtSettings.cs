using System.Security.Cryptography;

namespace Foxio.API.Services;

public sealed class JwtSettings
{
    public const string DevKeyFileName = ".foxio-dev-jwt.key";

    private static readonly string[] PlaceholderTokens =
    [
        "REPLACE_WITH",
        "CHANGE_IN_PRODUCTION",
        "YOUR_SECRET",
        "foxio_super_secret",
    ];

    public string Key { get; }
    public string Issuer { get; }
    public string Audience { get; }

    public JwtSettings(string key, string issuer, string audience)
    {
        Key = key;
        Issuer = issuer;
        Audience = audience;
    }

    public static bool IsValidKey(string? key)
    {
        if (string.IsNullOrWhiteSpace(key))
        {
            return false;
        }

        var trimmed = key.Trim();
        if (trimmed.Length < 32)
        {
            return false;
        }

        foreach (var token in PlaceholderTokens)
        {
            if (trimmed.Contains(token, StringComparison.OrdinalIgnoreCase))
            {
                return false;
            }
        }

        return true;
    }

    public static JwtSettings Resolve(IConfiguration config, IHostEnvironment env)
    {
        var configuredKey = config["Jwt:Key"];
        var issuer = string.IsNullOrWhiteSpace(config["Jwt:Issuer"])
            ? "FoxioAPI"
            : config["Jwt:Issuer"]!.Trim();
        var audience = string.IsNullOrWhiteSpace(config["Jwt:Audience"])
            ? "FoxioClient"
            : config["Jwt:Audience"]!.Trim();

        if (IsValidKey(configuredKey))
        {
            return new JwtSettings(configuredKey!.Trim(), issuer, audience);
        }

        if (!env.IsDevelopment())
        {
            throw new InvalidOperationException(
                "Jwt:Key belum dikonfigurasi atau terlalu pendek (minimal 32 karakter). " +
                "Set melalui environment variable Jwt__Key atau dotnet user-secrets."
            );
        }

        var devKeyPath = Path.Combine(env.ContentRootPath, DevKeyFileName);
        if (File.Exists(devKeyPath))
        {
            var existing = File.ReadAllText(devKeyPath).Trim();
            if (IsValidKey(existing))
            {
                return new JwtSettings(existing, issuer, audience);
            }
        }

        var generated = Convert.ToBase64String(RandomNumberGenerator.GetBytes(48));
        File.WriteAllText(devKeyPath, generated);
        Console.WriteLine(
            $"[Foxio Security] Jwt:Key belum diset. Membuat key development lokal di {devKeyPath} " +
            "(diabaikan oleh git). Untuk production, set env var Jwt__Key atau gunakan dotnet user-secrets."
        );

        return new JwtSettings(generated, issuer, audience);
    }
}
