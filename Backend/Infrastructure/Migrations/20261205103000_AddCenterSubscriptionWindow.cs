using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace Infrastructure.Migrations
{
    /// <inheritdoc />
    public partial class AddCenterSubscriptionWindow : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.AddColumn<DateTimeOffset>(
                name: "SubscriptionEndUtc",
                schema: "gaming",
                table: "Centers",
                type: "timestamp with time zone",
                nullable: true);

            migrationBuilder.AddColumn<DateTimeOffset>(
                name: "SubscriptionStartUtc",
                schema: "gaming",
                table: "Centers",
                type: "timestamp with time zone",
                nullable: true);
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DropColumn(
                name: "SubscriptionEndUtc",
                schema: "gaming",
                table: "Centers");

            migrationBuilder.DropColumn(
                name: "SubscriptionStartUtc",
                schema: "gaming",
                table: "Centers");
        }
    }
}
