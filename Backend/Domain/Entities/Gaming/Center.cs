using Domain.Common;
using Domain.Interfaces;

namespace Domain.Entities.Gaming;

/// <summary>
/// One gaming center. Its <see cref="Id"/> is the tenant key (TenantId ≡ CenterId).
/// </summary>
public class Center : BaseEntity, IAuditableEntity
{
    public Guid Id { get; set; } = Guid.NewGuid();
    public string CenterName { get; set; } = string.Empty;

    /// <summary>
    /// Disable flag for the whole center. Independent of the subscription window:
    /// false blocks login; true does not by itself renew the subscription.
    /// </summary>
    public bool IsActive { get; set; } = true;

    public DateTimeOffset CreatedAtUtc { get; set; } = DateTimeOffset.UtcNow;

    /// <summary>
    /// Inclusive UTC start of the customer's current subscription window.
    /// Null means the system owner has not set a subscription, so operational access stays closed.
    /// </summary>
    public DateTimeOffset? SubscriptionStartUtc { get; set; }

    /// <summary>
    /// Exclusive UTC end of the customer's current subscription window.
    /// Operational access requires UtcNow in [SubscriptionStartUtc, SubscriptionEndUtc).
    /// Null means no subscription is set. Enabling a disabled account does not change this value.
    /// </summary>
    public DateTimeOffset? SubscriptionEndUtc { get; set; }

    public ICollection<Device> Devices { get; set; } = new List<Device>();
    public ICollection<GamingSession> GamingSessions { get; set; } = new List<GamingSession>();
    public ICollection<Sale> Sales { get; set; } = new List<Sale>();
    public ICollection<Purchase> Purchases { get; set; } = new List<Purchase>();
    public ICollection<OperationalExpense> OperationalExpenses { get; set; } = new List<OperationalExpense>();

    public long GetPrimaryKey() => AuditPrimaryKey.FromGuid(Id);
    public Guid? GetPrimaryGuid() => Id;
}
