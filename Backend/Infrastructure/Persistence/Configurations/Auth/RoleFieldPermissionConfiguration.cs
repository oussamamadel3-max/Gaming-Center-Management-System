using Domain.Entities.Auth;
using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;

namespace Infrastructure.Persistence.Configurations.Auth;

public class RoleFieldPermissionConfiguration : IEntityTypeConfiguration<RoleFieldPermission>
{
    public void Configure(EntityTypeBuilder<RoleFieldPermission> builder)
    {
        builder.ToTable("RoleFieldPermissions", "public");
        builder.HasKey(x => new { x.RoleId, x.FieldPermissionId });

        builder.HasOne(x => x.Role)
            .WithMany()
            .HasForeignKey(x => x.RoleId)
            .OnDelete(DeleteBehavior.Cascade);

        builder.HasOne(x => x.FieldPermission)
            .WithMany()
            .HasForeignKey(x => x.FieldPermissionId)
            .OnDelete(DeleteBehavior.Cascade);
    }
}
