using Domain.Entities.Gaming;
using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;

namespace Infrastructure.Persistence.Configurations.Gaming;

public class PurchaseConfiguration : IEntityTypeConfiguration<Purchase>
{
    public void Configure(EntityTypeBuilder<Purchase> builder)
    {
        builder.ToTable("Purchases", "gaming");
        builder.HasKey(p => p.Id);
        builder.Property(p => p.ItemName).HasMaxLength(200).IsRequired();
        builder.Property(p => p.TotalPaidAmount).HasPrecision(18, 2);
        builder.Property(p => p.Description).HasMaxLength(1000);

        builder.HasOne(p => p.Center)
            .WithMany(c => c.Purchases)
            .HasForeignKey(p => p.CenterId)
            .OnDelete(DeleteBehavior.Restrict);

        builder.HasIndex(p => new { p.CenterId, p.PurchaseDateTimeUtc });
    }
}
