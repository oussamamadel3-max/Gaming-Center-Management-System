using Domain.Entities.Auth;
using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;

namespace Infrastructure.Persistence.Configurations.Auth;

public class UserRoleAssociationConfiguration : IEntityTypeConfiguration<UserRoleAssociation>
{
    public void Configure(EntityTypeBuilder<UserRoleAssociation> builder)
    {
        builder.ToTable("UserRoleAssociations", "public");
        builder.HasKey(ur => new { ur.UserId, ur.RoleId });
    }
}
