using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace Infrastructure.Migrations
{
    /// <inheritdoc />
    public partial class AddRangeQueryIndexesOnSalesAndSessions : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DropIndex(
                name: "IX_GamingSessions_CenterId_Status",
                schema: "gaming",
                table: "GamingSessions");

            migrationBuilder.CreateIndex(
                name: "IX_Sales_CenterId_SaleDateTimeUtc",
                schema: "gaming",
                table: "Sales",
                columns: new[] { "CenterId", "SaleDateTimeUtc" });

            migrationBuilder.CreateIndex(
                name: "IX_GamingSessions_CenterId_Status_EndTimeUtc",
                schema: "gaming",
                table: "GamingSessions",
                columns: new[] { "CenterId", "Status", "EndTimeUtc" });
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DropIndex(
                name: "IX_Sales_CenterId_SaleDateTimeUtc",
                schema: "gaming",
                table: "Sales");

            migrationBuilder.DropIndex(
                name: "IX_GamingSessions_CenterId_Status_EndTimeUtc",
                schema: "gaming",
                table: "GamingSessions");

            migrationBuilder.CreateIndex(
                name: "IX_GamingSessions_CenterId_Status",
                schema: "gaming",
                table: "GamingSessions",
                columns: new[] { "CenterId", "Status" });
        }
    }
}
