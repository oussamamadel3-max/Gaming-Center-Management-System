namespace Domain.Enums;

/// <summary>
/// تصنيفات عناصر البيع/الشراء.
/// ColdDrinks = مشروبات باردة, HotDrinks = مشروبات ساخنة,
/// Food = أطعمة, Snacks = وجبات خفيفة, Other = أخرى.
/// </summary>
public enum SaleItemCategory
{
    /// <summary>مشروبات باردة</summary>
    ColdDrinks = 1,
    /// <summary>مشروبات ساخنة</summary>
    HotDrinks = 2,
    /// <summary>أطعمة</summary>
    Food = 3,
    /// <summary>وجبات خفيفة</summary>
    Snacks = 4,
    /// <summary>أخرى</summary>
    Other = 5
}
