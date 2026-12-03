using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace Infrastructure.Migrations
{
    /// <inheritdoc />
    public partial class HardenAuditLogsAndCleanUnusedAuthSchema : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DropColumn(
                name: "LoginLockoutTier",
                schema: "public",
                table: "AspNetUsers");

            migrationBuilder.Sql("""
                DELETE FROM public."Permissions"
                WHERE "Name" = 'AuditLog.View';

                CREATE OR REPLACE FUNCTION public.prevent_audit_logs_mutation()
                RETURNS trigger
                LANGUAGE plpgsql
                AS $$
                BEGIN
                    RAISE EXCEPTION 'AuditLogs table is append-only; UPDATE, DELETE, and TRUNCATE are forbidden.'
                        USING ERRCODE = '42501';
                END;
                $$;

                CREATE TRIGGER trg_audit_logs_append_only_row
                BEFORE UPDATE OR DELETE ON public."AuditLogs"
                FOR EACH ROW
                EXECUTE FUNCTION public.prevent_audit_logs_mutation();

                CREATE TRIGGER trg_audit_logs_append_only_truncate
                BEFORE TRUNCATE ON public."AuditLogs"
                FOR EACH STATEMENT
                EXECUTE FUNCTION public.prevent_audit_logs_mutation();
                """);
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.Sql("""
                DROP TRIGGER IF EXISTS trg_audit_logs_append_only_truncate ON public."AuditLogs";
                DROP TRIGGER IF EXISTS trg_audit_logs_append_only_row ON public."AuditLogs";
                DROP FUNCTION IF EXISTS public.prevent_audit_logs_mutation();
                """);

            migrationBuilder.AddColumn<int>(
                name: "LoginLockoutTier",
                schema: "public",
                table: "AspNetUsers",
                type: "integer",
                nullable: false,
                defaultValue: 0);
        }
    }
}
