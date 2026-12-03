using Domain.Entities.Auth;
using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;

namespace Infrastructure.Persistence.Configurations.Auth;

public class FieldPermissionConfiguration : IEntityTypeConfiguration<FieldPermission>
{
    public void Configure(EntityTypeBuilder<FieldPermission> builder)
    {
        builder.ToTable("FieldPermissions", "public");
        builder.HasKey(f => f.Id);
        builder.Property(f => f.EntityName).HasMaxLength(200).IsRequired();
        builder.Property(f => f.FieldName).HasMaxLength(200).IsRequired();
        builder.Property(f => f.DisplayName).HasMaxLength(250).IsRequired();
        builder.HasIndex(f => new { f.EntityName, f.FieldName }).IsUnique();
    }
}
