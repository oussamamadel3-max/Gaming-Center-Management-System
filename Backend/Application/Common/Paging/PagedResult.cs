namespace Application.Common.Paging;

/// <summary>
/// One page of rows plus the count of the full filtered set. The database applies the skip and take.
/// </summary>
public sealed class PagedResult<T>
{
    public IReadOnlyList<T> Items { get; init; } = [];
    public int Page { get; init; }
    public int PageSize { get; init; }
    public int TotalCount { get; init; }
    public int TotalPages => PageSize <= 0 ? 0 : (int)Math.Ceiling(TotalCount / (double)PageSize);
    public bool HasNextPage => Page < TotalPages;

    /// <summary>Wraps an already-paged query result. <paramref name="items"/> must not be the full table.</summary>
    public static PagedResult<T> Create(IReadOnlyList<T> items, int totalCount, PageRequest page) => new()
    {
        Items = items,
        TotalCount = totalCount,
        Page = page.Page,
        PageSize = page.PageSize
    };
}
