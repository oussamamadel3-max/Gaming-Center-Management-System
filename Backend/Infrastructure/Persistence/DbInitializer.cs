using Application.Common.Permissions;
using Application.Common.Security;
using Domain.Entities.Auth;
using Infrastructure.Identity.Services;
using Microsoft.AspNetCore.Identity;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Configuration;
using Microsoft.Extensions.DependencyInjection;
using Microsoft.Extensions.Hosting;

namespace Infrastructure.Persistence;

public static class DbInitializer
{
    public static async Task SeedAsync(IServiceProvider services)
    {
        using var scope = services.CreateScope();
        var sp = scope.ServiceProvider;
        var db = sp.GetRequiredService<AppDbContext>();
        var roleManager = sp.GetRequiredService<RoleManager<Role>>();
        var userManager = sp.GetRequiredService<UserManager<User>>();
        var configuration = sp.GetRequiredService<IConfiguration>();
        var environment = sp.GetRequiredService<IHostEnvironment>();

        var hasMigrations = db.Database.GetMigrations().Any();
        if (hasMigrations)
            await db.Database.MigrateAsync();
        else
            await db.Database.EnsureCreatedAsync();


        await EnsureRoleAsync(roleManager, UserAccountStore.CenterOwnerRole, "Center owner operator");
        await EnsureRoleAsync(roleManager, UserAccountStore.ServiceProviderRole, "Platform service provider");

        var catalog = BuildPermissionCatalog();
        foreach (var (name, displayName, module) in catalog)
        {
            if (await db.Permissions.AnyAsync(p => p.Name == name))
                continue;

            db.Permissions.Add(new Permission
            {
                Name = name,
                DisplayName = displayName,
                Module = module,
                IsActive = true
            });
        }

        await db.SaveChangesAsync();

        var centerOwner = await roleManager.FindByNameAsync(UserAccountStore.CenterOwnerRole)
            ?? throw new InvalidOperationException("CenterOwner role missing.");
        var serviceProvider = await roleManager.FindByNameAsync(UserAccountStore.ServiceProviderRole)
            ?? throw new InvalidOperationException("ServiceProvider role missing.");

        var centerOwnerPermissionNames = catalog
            .Select(c => c.Name)
            .Where(n => n != SystemPermissions.ServiceProvider.ManageCenters
                        && n != SystemPermissions.Centers.Provision
                        && n != SystemPermissions.Accounts.Manage)
            .ToList();

        await EnsureRolePermissionsAsync(db, centerOwner.Id, centerOwnerPermissionNames);
        await EnsureRolePermissionsAsync(db, serviceProvider.Id, new[]
        {
            SystemPermissions.ServiceProvider.ManageCenters,
            SystemPermissions.Accounts.Manage
        });

        await RemoveRolePermissionAsync(db, serviceProvider.Id, SystemPermissions.Centers.View);

        if (EnvironmentBoundary.AllowsDemoSystemOwner(environment.EnvironmentName))
        {
            var userName = configuration["Seed:ServiceProviderUserName"] ?? "provider";
            var password = configuration["Seed:ServiceProviderPassword"];
            if (string.IsNullOrWhiteSpace(password))
                throw new InvalidOperationException("Seed:ServiceProviderPassword is required in Development and must be supplied by the environment.");

            var existing = await userManager.FindByNameAsync(userName);
            if (existing is null)
            {
                var user = new User
                {
                    UserName = userName,
                    Email = $"{userName}@local.dev",
                    FullName = "Demo Service Provider",
                    IsActive = true,
                    EmailConfirmed = true,
                    CreationDate = DateTimeOffset.UtcNow
                };

                var created = await userManager.CreateAsync(user, password);
                if (created.Succeeded)
                {
                    await userManager.AddToRoleAsync(user, UserAccountStore.ServiceProviderRole);
                    db.UserRoleAssociations.Add(new UserRoleAssociation
                    {
                        UserId = user.Id,
                        RoleId = serviceProvider.Id
                    });
                    await db.SaveChangesAsync();
                }
            }
        }
    }

    private static async Task EnsureRoleAsync(RoleManager<Role> roleManager, string name, string description)
    {
        if (await roleManager.RoleExistsAsync(name))
            return;

        await roleManager.CreateAsync(new Role
        {
            Name = name,
            NormalizedName = name.ToUpperInvariant(),
            Description = description,
            IsSystemRole = true,
            IsActive = true
        });
    }

    private static async Task EnsureRolePermissionsAsync(AppDbContext db, string roleId, IEnumerable<string> permissionNames)
    {
        var names = permissionNames.Distinct(StringComparer.OrdinalIgnoreCase).ToList();
        var permissions = await db.Permissions.AsNoTracking()
            .Where(p => names.Contains(p.Name))
            .ToListAsync();

        var existing = await db.RolePermissions
            .Where(rp => rp.RoleId == roleId)
            .Select(rp => rp.PermissionId)
            .ToListAsync();

        foreach (var permission in permissions)
        {
            if (existing.Contains(permission.Id))
                continue;

            db.RolePermissions.Add(new RolePermission
            {
                RoleId = roleId,
                PermissionId = permission.Id
            });
        }

        await db.SaveChangesAsync();
    }

    /// <summary>
    /// Drops a previously seeded role permission that the product no longer grants.
    /// </summary>
    private static async Task RemoveRolePermissionAsync(AppDbContext db, string roleId, string permissionName)
    {
        var permission = await db.Permissions.AsNoTracking()
            .FirstOrDefaultAsync(p => p.Name == permissionName);
        if (permission is null)
            return;

        var link = await db.RolePermissions
            .FirstOrDefaultAsync(rp => rp.RoleId == roleId && rp.PermissionId == permission.Id);
        if (link is null)
            return;

        db.RolePermissions.Remove(link);
        await db.SaveChangesAsync();
    }

    private static IReadOnlyList<(string Name, string DisplayName, string Module)> BuildPermissionCatalog()
    {
        return new List<(string, string, string)>
        {
            (SystemPermissions.Auth.Login, "Login", SystemPermissions.Auth.Module),
            (SystemPermissions.Auth.Refresh, "Refresh", SystemPermissions.Auth.Module),
            (SystemPermissions.Auth.Logout, "Logout", SystemPermissions.Auth.Module),
            (SystemPermissions.Auth.ManageUsers, "Manage users", SystemPermissions.Auth.Module),

            (SystemPermissions.Centers.Provision, "Provision centers", SystemPermissions.Centers.Module),
            (SystemPermissions.Centers.View, "View centers", SystemPermissions.Centers.Module),
            (SystemPermissions.Centers.Manage, "Manage centers", SystemPermissions.Centers.Module),

            (SystemPermissions.Devices.View, "View devices", SystemPermissions.Devices.Module),
            (SystemPermissions.Devices.Create, "Create devices", SystemPermissions.Devices.Module),
            (SystemPermissions.Devices.Update, "Update devices", SystemPermissions.Devices.Module),
            (SystemPermissions.Devices.ChangeStatus, "Change device status", SystemPermissions.Devices.Module),

            (SystemPermissions.Sessions.View, "View sessions", SystemPermissions.Sessions.Module),
            (SystemPermissions.Sessions.Start, "Start sessions", SystemPermissions.Sessions.Module),
            (SystemPermissions.Sessions.End, "End sessions", SystemPermissions.Sessions.Module),

            (SystemPermissions.Sales.View, "View sales", SystemPermissions.Sales.Module),
            (SystemPermissions.Sales.Create, "Create sales", SystemPermissions.Sales.Module),

            (SystemPermissions.Purchases.View, "View purchases", SystemPermissions.Purchases.Module),
            (SystemPermissions.Purchases.Create, "Create purchases", SystemPermissions.Purchases.Module),

            (SystemPermissions.Expenses.View, "View expenses", SystemPermissions.Expenses.Module),
            (SystemPermissions.Expenses.Create, "Create expenses", SystemPermissions.Expenses.Module),

            (SystemPermissions.Reports.View, "View reports", SystemPermissions.Reports.Module),
            (SystemPermissions.Dashboard.View, "View dashboard", SystemPermissions.Dashboard.Module),

            (SystemPermissions.ServiceProvider.ManageCenters, "Manage centers (service provider)", SystemPermissions.ServiceProvider.Module),
            (SystemPermissions.Accounts.Manage, "Manage customer accounts", SystemPermissions.Accounts.Module)
        };
    }
}
