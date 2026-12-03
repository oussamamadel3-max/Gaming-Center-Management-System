using Domain.Entities.Gaming;
using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;

namespace Infrastructure.Persistence.Configurations.Gaming;

public class DeviceConfiguration : IEntityTypeConfiguration<Device>
{
    public void Configure(EntityTypeBuilder<Device> builder)
    {
        builder.ToTable("Devices", "gaming");
        builder.HasKey(d => d.Id);
        builder.Property(d => d.Name).HasMaxLength(150).IsRequired();
        builder.Property(d => d.IndicativeHourlyRate).HasPrecision(18, 2);
        builder.HasIndex(d => new { d.CenterId, d.Name }).IsUnique();

        builder.HasOne(d => d.Center)
            .WithMany(c => c.Devices)
            .HasForeignKey(d => d.CenterId)
            .OnDelete(DeleteBehavior.Restrict);
    }
}
