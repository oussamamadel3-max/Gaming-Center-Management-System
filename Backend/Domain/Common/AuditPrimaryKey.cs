using System.Globalization;

namespace Domain.Common;

/// <summary>
/// Converts string / Guid primary keys to a long value suitable for audit storage.
/// </summary>
public static class AuditPrimaryKey
{
    public static long FromString(string? id)
    {
        if (string.IsNullOrWhiteSpace(id))
            return 0;

        if (long.TryParse(id, NumberStyles.Integer, CultureInfo.InvariantCulture, out var numeric))
            return numeric;

        if (Guid.TryParse(id, out var guid))
            return FromGuid(guid);

        return StableHash(id);
    }

    public static long FromGuid(Guid id)
    {
        var bytes = id.ToByteArray();
        return BitConverter.ToInt64(bytes, 0);
    }

    private static long StableHash(string value)
    {
        unchecked
        {
            long hash = 23;
            foreach (var c in value)
                hash = (hash * 31) + c;
            return hash;
        }
    }
}
