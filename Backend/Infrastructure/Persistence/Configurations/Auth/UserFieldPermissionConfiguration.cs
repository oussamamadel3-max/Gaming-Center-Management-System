using Domain.Entities.Auth;
using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;

namespace Infrastructure.Persistence.Configurations.Auth;

public class UserFieldPermissionConfiguration : IEntityTypeConfiguration<UserFieldPermission>
{
    public void Configure(EntityTypeBuilder<UserFieldPermission> builder)
    {
        builder.ToTable("UserFieldPermissions", "public");
        builder.HasKey(x => new { x.UserId, x.FieldPermissionId });

        builder.HasOne(x => x.User)
            .WithMany()
            .HasForeignKey(x => x.UserId)
            .OnDelete(DeleteBehavior.Cascade);

        builder.HasOne(x => x.FieldPermission)
            .WithMany()
            .HasForeignKey(x => x.FieldPermissionId)
            .OnDelete(DeleteBehavior.Cascade);
    }
}
