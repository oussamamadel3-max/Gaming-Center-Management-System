# EF Core migrations

`InitialCreate` is already present. Apply it (or create a new migration) from the Backend folder:

```bash
dotnet ef database update -p Infrastructure -s API
dotnet ef migrations add <Name> -p Infrastructure -s API
```

Requires the `dotnet-ef` tool (`dotnet tool install -g dotnet-ef`).
