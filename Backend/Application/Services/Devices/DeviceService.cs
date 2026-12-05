using Application.Common.Security;
using Application.Dtos.Devices;
using Application.Exceptions;
using Application.Interfaces.Repositories;
using Application.Interfaces.Services;
using Domain.Entities.Gaming;
using Domain.Enums;
using Mapster;

namespace Application.Services.Devices;

public class DeviceService : IDeviceService
{
    private readonly IUnitOfWork _unitOfWork;
    private readonly CenterScopeGate _centerScopeGate;

    public DeviceService(IUnitOfWork unitOfWork, CenterScopeGate centerScopeGate)
    {
        _unitOfWork = unitOfWork;
        _centerScopeGate = centerScopeGate;
    }

    public async Task<DeviceDto> CreateAsync(CreateDeviceRequest request, CancellationToken cancellationToken = default)
    {
        var centerId = await OperationalCenter.RequireAsync(_centerScopeGate, _unitOfWork, cancellationToken);

        if (request.Status == DeviceStatus.Busy)
            throw new BadRequestException("لا يمكن إنشاء جهاز بحالة مشغول.");

        if (await _unitOfWork.Devices.ExistsDeviceNameAsync(centerId, request.Name, null, cancellationToken))
            throw new ConflictException("يوجد جهاز بنفس الاسم داخل هذا المركز.");

        var device = new Device
        {
            Id = Guid.NewGuid(),
            CenterId = centerId,
            Name = request.Name.Trim(),
            DeviceType = request.DeviceType,
            IndicativeHourlyRate = request.IndicativeHourlyRate,
            Status = request.Status == default ? DeviceStatus.Available : request.Status,
            CreatedAtUtc = DateTimeOffset.UtcNow,
            CreatedAt = DateTimeOffset.UtcNow
        };

        _unitOfWork.Devices.Add(device);
        await _unitOfWork.SaveChangesAsync(cancellationToken);
        return device.Adapt<DeviceDto>();
    }

    public async Task<DeviceDto> UpdateAsync(Guid id, UpdateDeviceRequest request, CancellationToken cancellationToken = default)
    {
        var centerId = await OperationalCenter.RequireAsync(_centerScopeGate, _unitOfWork, cancellationToken);
        var device = await _unitOfWork.Devices.GetByIdForCenterAsync(id, centerId, cancellationToken)
            ?? throw new NotFoundException("الجهاز", id);

        if (await _unitOfWork.Devices.ExistsDeviceNameAsync(centerId, request.Name, id, cancellationToken))
            throw new ConflictException("يوجد جهاز بنفس الاسم داخل هذا المركز.");

        device.Name = request.Name.Trim();
        device.DeviceType = request.DeviceType;
        device.IndicativeHourlyRate = request.IndicativeHourlyRate;
        device.UpdatedAt = DateTimeOffset.UtcNow;

        _unitOfWork.Devices.Update(device);
        await _unitOfWork.SaveChangesAsync(cancellationToken);
        return device.Adapt<DeviceDto>();
    }

    public async Task<DeviceDto> ChangeStatusAsync(Guid id, ChangeDeviceStatusRequest request, CancellationToken cancellationToken = default)
    {
        var centerId = await OperationalCenter.RequireAsync(_centerScopeGate, _unitOfWork, cancellationToken);
        var device = await _unitOfWork.Devices.GetByIdForCenterAsync(id, centerId, cancellationToken)
            ?? throw new NotFoundException("الجهاز", id);

        if (request.Status == DeviceStatus.Busy)
            throw new BadRequestException("لا يمكن تعيين حالة مشغول يدوياً.");

        if (device.Status == DeviceStatus.Busy)
        {
            var active = await _unitOfWork.GamingSessions.GetActiveSessionForDeviceAsync(device.Id, cancellationToken);
            if (active is not null)
                throw new ConflictException("لا يمكن تغيير حالة جهاز مشغول قبل إنهاء جلسته النشطة.");
        }

        device.Status = request.Status;
        device.UpdatedAt = DateTimeOffset.UtcNow;
        _unitOfWork.Devices.Update(device);
        await _unitOfWork.SaveChangesAsync(cancellationToken);
        return device.Adapt<DeviceDto>();
    }

    public async Task<DeviceDto> GetByIdAsync(Guid id, CancellationToken cancellationToken = default)
    {
        var centerId = await OperationalCenter.RequireAsync(_centerScopeGate, _unitOfWork, cancellationToken);
        var device = await _unitOfWork.Devices.GetByIdForCenterAsync(id, centerId, cancellationToken)
            ?? throw new NotFoundException("الجهاز", id);
        return device.Adapt<DeviceDto>();
    }

    public async Task<IReadOnlyList<DeviceDto>> ListAsync(DeviceFilter? filter = null, CancellationToken cancellationToken = default)
    {
        var centerId = await OperationalCenter.RequireAsync(_centerScopeGate, _unitOfWork, cancellationToken);
        var devices = await _unitOfWork.Devices.GetDevicesByCenterAsync(centerId, filter?.Status, cancellationToken);

        IEnumerable<Device> query = devices;
        if (filter?.DeviceType is not null)
            query = query.Where(d => d.DeviceType == filter.DeviceType);
        if (!string.IsNullOrWhiteSpace(filter?.Search))
        {
            var term = filter.Search.Trim();
            query = query.Where(d => d.Name.Contains(term, StringComparison.OrdinalIgnoreCase));
        }

        return query.Select(d => d.Adapt<DeviceDto>()).ToList();
    }
}
