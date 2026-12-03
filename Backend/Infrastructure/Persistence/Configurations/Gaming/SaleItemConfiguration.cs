using Domain.Entities.Gaming;
using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;

namespace Infrastructure.Persistence.Configurations.Gaming;

public class SaleItemConfiguration : IEntityTypeConfiguration<SaleItem>
{
    public void Configure(EntityTypeBuilder<SaleItem> builder)
    {
        builder.ToTable("SaleItems", "gaming");
        builder.HasKey(i => i.Id);
        builder.Property(i => i.ItemName).HasMaxLength(200).IsRequired();
        builder.Property(i => i.UnitPrice).HasPrecision(18, 2);
        builder.Property(i => i.LineTotal).HasPrecision(18, 2);
        builder.HasIndex(i => new { i.SaleId, i.ItemName });

        // GIN trigram index to keep ILike(ItemName, prefix + '%') auto-suggest within the
        // NFR-002 300ms target as SaleItems grows, instead of a full sequential scan.
        builder.HasIndex(i => i.ItemName)
            .HasMethod("gin")
            .HasOperators("gin_trgm_ops")
            .HasDatabaseName("IX_SaleItems_ItemName_Trgm");
    }
}
