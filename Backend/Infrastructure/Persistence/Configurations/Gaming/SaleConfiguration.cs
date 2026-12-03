using Domain.Entities.Gaming;
using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;

namespace Infrastructure.Persistence.Configurations.Gaming;

public class SaleConfiguration : IEntityTypeConfiguration<Sale>
{
    public void Configure(EntityTypeBuilder<Sale> builder)
    {
        builder.ToTable("Sales", "gaming");
        builder.HasKey(s => s.Id);
        builder.Property(s => s.TotalAmount).HasPrecision(18, 2);
        builder.HasIndex(s => new { s.CenterId, s.SaleNumber }).IsUnique();
        builder.HasIndex(s => new { s.CenterId, s.SaleDateTimeUtc });

        builder.HasOne(s => s.Center)
            .WithMany(c => c.Sales)
            .HasForeignKey(s => s.CenterId)
            .OnDelete(DeleteBehavior.Restrict);

        builder.HasOne(s => s.GamingSession)
            .WithMany(g => g.Sales)
            .HasForeignKey(s => s.GamingSessionId)
            .OnDelete(DeleteBehavior.SetNull);

        builder.HasMany(s => s.Items)
            .WithOne(i => i.Sale)
            .HasForeignKey(i => i.SaleId)
            .OnDelete(DeleteBehavior.Cascade);
    }
}
