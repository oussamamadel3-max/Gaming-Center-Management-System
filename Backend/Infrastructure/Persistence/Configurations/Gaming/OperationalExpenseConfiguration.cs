using Domain.Entities.Gaming;
using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;

namespace Infrastructure.Persistence.Configurations.Gaming;

public class OperationalExpenseConfiguration : IEntityTypeConfiguration<OperationalExpense>
{
    public void Configure(EntityTypeBuilder<OperationalExpense> builder)
    {
        builder.ToTable("OperationalExpenses", "gaming");
        builder.HasKey(e => e.Id);
        builder.Property(e => e.Amount).HasPrecision(18, 2);
        builder.Property(e => e.Description).HasMaxLength(1000);

        builder.HasOne(e => e.Center)
            .WithMany(c => c.OperationalExpenses)
            .HasForeignKey(e => e.CenterId)
            .OnDelete(DeleteBehavior.Restrict);

        builder.HasIndex(e => new { e.CenterId, e.ExpenseDateTimeUtc });
    }
}
