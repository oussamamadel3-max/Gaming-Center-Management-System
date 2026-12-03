using System;
using Microsoft.EntityFrameworkCore.Migrations;
using Npgsql.EntityFrameworkCore.PostgreSQL.Metadata;

#nullable disable

namespace Infrastructure.Migrations
{
    /// <inheritdoc />
    public partial class RemoveUnusedEntitiesAndAddItemNameTrigramIndex : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DropTable(
                name: "Attachments",
                schema: "public");

            migrationBuilder.DropTable(
                name: "RoleFieldPermissions",
                schema: "public");

            migrationBuilder.DropTable(
                name: "UserFieldPermissions",
                schema: "public");

            migrationBuilder.DropTable(
                name: "FieldPermissions",
                schema: "public");

            migrationBuilder.AlterDatabase()
                .Annotation("Npgsql:PostgresExtension:pg_trgm", ",,");

            migrationBuilder.CreateIndex(
                name: "IX_SaleItems_ItemName_Trgm",
                schema: "gaming",
                table: "SaleItems",
                column: "ItemName")
                .Annotation("Npgsql:IndexMethod", "gin")
                .Annotation("Npgsql:IndexOperators", new[] { "gin_trgm_ops" });
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DropIndex(
                name: "IX_SaleItems_ItemName_Trgm",
                schema: "gaming",
                table: "SaleItems");

            migrationBuilder.AlterDatabase()
                .OldAnnotation("Npgsql:PostgresExtension:pg_trgm", ",,");

            migrationBuilder.CreateTable(
                name: "Attachments",
                schema: "public",
                columns: table => new
                {
                    Id = table.Column<Guid>(type: "uuid", nullable: false),
                    CenterId = table.Column<Guid>(type: "uuid", nullable: true),
                    ContentType = table.Column<string>(type: "character varying(150)", maxLength: 150, nullable: false),
                    FileName = table.Column<string>(type: "character varying(260)", maxLength: 260, nullable: false),
                    OwnerGuid = table.Column<Guid>(type: "uuid", nullable: true),
                    OwnerId = table.Column<long>(type: "bigint", nullable: true),
                    OwnerType = table.Column<string>(type: "character varying(100)", maxLength: 100, nullable: false),
                    RelativePath = table.Column<string>(type: "character varying(500)", maxLength: 500, nullable: false),
                    SizeBytes = table.Column<long>(type: "bigint", nullable: false),
                    StoredFileName = table.Column<string>(type: "character varying(260)", maxLength: 260, nullable: false),
                    UploadedAtUtc = table.Column<DateTimeOffset>(type: "timestamp with time zone", nullable: false),
                    UploadedBy = table.Column<string>(type: "character varying(256)", maxLength: 256, nullable: true)
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK_Attachments", x => x.Id);
                });

            migrationBuilder.CreateTable(
                name: "FieldPermissions",
                schema: "public",
                columns: table => new
                {
                    Id = table.Column<int>(type: "integer", nullable: false)
                        .Annotation("Npgsql:ValueGenerationStrategy", NpgsqlValueGenerationStrategy.IdentityByDefaultColumn),
                    DefaultAccess = table.Column<int>(type: "integer", nullable: false),
                    DisplayName = table.Column<string>(type: "character varying(250)", maxLength: 250, nullable: false),
                    EntityName = table.Column<string>(type: "character varying(200)", maxLength: 200, nullable: false),
                    FieldName = table.Column<string>(type: "character varying(200)", maxLength: 200, nullable: false),
                    IsActive = table.Column<bool>(type: "boolean", nullable: false)
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK_FieldPermissions", x => x.Id);
                });

            migrationBuilder.CreateTable(
                name: "RoleFieldPermissions",
                schema: "public",
                columns: table => new
                {
                    RoleId = table.Column<string>(type: "text", nullable: false),
                    FieldPermissionId = table.Column<int>(type: "integer", nullable: false),
                    Access = table.Column<int>(type: "integer", nullable: false)
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK_RoleFieldPermissions", x => new { x.RoleId, x.FieldPermissionId });
                    table.ForeignKey(
                        name: "FK_RoleFieldPermissions_AspNetRoles_RoleId",
                        column: x => x.RoleId,
                        principalSchema: "public",
                        principalTable: "AspNetRoles",
                        principalColumn: "Id",
                        onDelete: ReferentialAction.Cascade);
                    table.ForeignKey(
                        name: "FK_RoleFieldPermissions_FieldPermissions_FieldPermissionId",
                        column: x => x.FieldPermissionId,
                        principalSchema: "public",
                        principalTable: "FieldPermissions",
                        principalColumn: "Id",
                        onDelete: ReferentialAction.Cascade);
                });

            migrationBuilder.CreateTable(
                name: "UserFieldPermissions",
                schema: "public",
                columns: table => new
                {
                    UserId = table.Column<string>(type: "text", nullable: false),
                    FieldPermissionId = table.Column<int>(type: "integer", nullable: false),
                    Access = table.Column<int>(type: "integer", nullable: false)
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK_UserFieldPermissions", x => new { x.UserId, x.FieldPermissionId });
                    table.ForeignKey(
                        name: "FK_UserFieldPermissions_AspNetUsers_UserId",
                        column: x => x.UserId,
                        principalSchema: "public",
                        principalTable: "AspNetUsers",
                        principalColumn: "Id",
                        onDelete: ReferentialAction.Cascade);
                    table.ForeignKey(
                        name: "FK_UserFieldPermissions_FieldPermissions_FieldPermissionId",
                        column: x => x.FieldPermissionId,
                        principalSchema: "public",
                        principalTable: "FieldPermissions",
                        principalColumn: "Id",
                        onDelete: ReferentialAction.Cascade);
                });

            migrationBuilder.CreateIndex(
                name: "IX_Attachments_OwnerType_OwnerGuid",
                schema: "public",
                table: "Attachments",
                columns: new[] { "OwnerType", "OwnerGuid" });

            migrationBuilder.CreateIndex(
                name: "IX_FieldPermissions_EntityName_FieldName",
                schema: "public",
                table: "FieldPermissions",
                columns: new[] { "EntityName", "FieldName" },
                unique: true);

            migrationBuilder.CreateIndex(
                name: "IX_RoleFieldPermissions_FieldPermissionId",
                schema: "public",
                table: "RoleFieldPermissions",
                column: "FieldPermissionId");

            migrationBuilder.CreateIndex(
                name: "IX_UserFieldPermissions_FieldPermissionId",
                schema: "public",
                table: "UserFieldPermissions",
                column: "FieldPermissionId");
        }
    }
}
