using Application.Exceptions;

namespace Application.Common.Paging;

/// <summary>
/// One page of a list query. <see cref="Page"/> starts at 1 and <see cref="PageSize"/> is from 1 to 100.
/// </summary>
public readonly record struct PageRequest(int Page, int PageSize)
{
    public const int DefaultPage = 1;
    public const int DefaultPageSize = 20;
    public const int MaxPageSize = 100;

    /// <summary>Rows to skip before this page.</summary>
    public int Skip => (Page - 1) * PageSize;

    /// <summary>
    /// Uses the defaults when a value is omitted. Rejects a page below 1 or a size outside 1..100.
    /// </summary>
    public static PageRequest Normalize(int? page, int? pageSize)
    {
        var resolvedPage = page ?? DefaultPage;
        var resolvedSize = pageSize ?? DefaultPageSize;
        if (resolvedPage < 1 || resolvedSize < 1 || resolvedSize > MaxPageSize)
            throw new BadRequestException("قيمة page أو pageSize غير صالحة.");

        return new PageRequest(resolvedPage, resolvedSize);
    }
}
