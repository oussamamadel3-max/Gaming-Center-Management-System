using Domain.Entities.Gaming;
using Domain.Enums;
using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;

namespace Infrastructure.Persistence.Configurations.Gaming;

public class GamingSessionConfiguration : IEntityTypeConfiguration<GamingSession>
{
    public void Configure(EntityTypeBuilder<GamingSession> builder)
    {
        builder.ToTable("GamingSessions", "gaming");
        builder.HasKey(s => s.Id);
        builder.Property(s => s.ManualPlayCost).HasPrecision(18, 2);

        builder.HasIndex(s => s.DeviceId)
            .IsUnique()
            .HasFilter($"\"Status\" = {(int)SessionStatus.Active}");

        builder.HasIndex(s => new { s.CenterId, s.Status, s.EndTimeUtc });

        builder.HasOne(s => s.Center)
            .WithMany(c => c.GamingSessions)
            .HasForeignKey(s => s.CenterId)
            .OnDelete(DeleteBehavior.Restrict);

        builder.HasOne(s => s.Device)
            .WithMany(d => d.GamingSessions)
            .HasForeignKey(s => s.DeviceId)
            .OnDelete(DeleteBehavior.Restrict);
    }
}
