using Domain.Entities.Gaming;
using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;

namespace Infrastructure.Persistence.Configurations.Gaming;

public class CenterConfiguration : IEntityTypeConfiguration<Center>
{
    public void Configure(EntityTypeBuilder<Center> builder)
    {
        builder.ToTable("Centers", "gaming");
        builder.HasKey(c => c.Id);
        builder.Property(c => c.CenterName).HasMaxLength(200).IsRequired();
        builder.HasIndex(c => c.CenterName).IsUnique();
        builder.Property(c => c.SubscriptionStartUtc);
        builder.Property(c => c.SubscriptionEndUtc);
    }
}
