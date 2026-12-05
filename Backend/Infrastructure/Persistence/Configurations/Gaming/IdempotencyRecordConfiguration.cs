using Domain.Entities.Gaming;
using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;

namespace Infrastructure.Persistence.Configurations.Gaming;

public class IdempotencyRecordConfiguration : IEntityTypeConfiguration<IdempotencyRecord>
{
    public void Configure(EntityTypeBuilder<IdempotencyRecord> builder)
    {
        builder.ToTable("IdempotencyRecords", "gaming");
        builder.HasKey(r => r.Id);
        builder.Property(r => r.Scope).HasMaxLength(64).IsRequired();
        builder.Property(r => r.Key).HasMaxLength(200).IsRequired();
        builder.Property(r => r.RequestHash).HasMaxLength(64).IsRequired();
        builder.Property(r => r.ResourceType).HasMaxLength(32);
        builder.Property(r => r.ResourceId).HasMaxLength(64);
        builder.Property(r => r.ResponseJson).IsRequired(false);
        builder.HasIndex(r => new { r.Scope, r.Key }).IsUnique();
    }
}
