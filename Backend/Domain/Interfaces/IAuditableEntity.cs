namespace Domain.Interfaces;

public interface IAuditableEntity
{
    long GetPrimaryKey();
    Guid? GetPrimaryGuid() => null;
}
