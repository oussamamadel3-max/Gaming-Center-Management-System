namespace Application.Common.Permissions;

public static class SystemPermissions
{
    public static class Auth
    {
        public const string Module = "Auth";
        public const string Login = "Auth.Login";
        public const string Refresh = "Auth.Refresh";
        public const string Logout = "Auth.Logout";
        public const string ManageUsers = "Auth.ManageUsers";
    }

    public static class Centers
    {
        public const string Module = "Centers";
        public const string Provision = "Centers.Provision";
        public const string View = "Centers.View";
        public const string Manage = "Centers.Manage";
    }

    public static class Devices
    {
        public const string Module = "Devices";
        public const string View = "Devices.View";
        public const string Create = "Devices.Create";
        public const string Update = "Devices.Update";
        public const string ChangeStatus = "Devices.ChangeStatus";
    }

    public static class Sessions
    {
        public const string Module = "Sessions";
        public const string View = "Sessions.View";
        public const string Start = "Sessions.Start";
        public const string End = "Sessions.End";
    }

    public static class Sales
    {
        public const string Module = "Sales";
        public const string View = "Sales.View";
        public const string Create = "Sales.Create";
    }

    public static class Purchases
    {
        public const string Module = "Purchases";
        public const string View = "Purchases.View";
        public const string Create = "Purchases.Create";
    }

    public static class Expenses
    {
        public const string Module = "Expenses";
        public const string View = "Expenses.View";
        public const string Create = "Expenses.Create";
    }

    public static class Reports
    {
        public const string Module = "Reports";
        public const string View = "Reports.View";
    }

    public static class Dashboard
    {
        public const string Module = "Dashboard";
        public const string View = "Dashboard.View";
    }

    /// <summary>Service provider (platform operator) permissions.</summary>
    public static class ServiceProvider
    {
        public const string Module = "ServiceProvider";
        public const string ManageCenters = "ServiceProvider.ManageCenters";
    }

    /// <summary>
    /// Customer-account administration. Granted only to the system owner (ServiceProvider role).
    /// </summary>
    public static class Accounts
    {
        public const string Module = "Accounts";
        public const string Manage = "Accounts.Manage";
    }
}
