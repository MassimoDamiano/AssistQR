using System.Security.Claims;
using AssistQR.Api.Controllers;
using AssistQR.Api.DTOs.Attendance;
using AssistQR.Api.Models;
using AssistQR.Api.Services.Interfaces;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Mvc;

namespace AssistQR.Api.Tests.Controllers;

public class AttendanceControllerTests
{
    private sealed class FakeAttendanceService(AttendanceResultCode result) : IAttendanceService
    {
        public bool ClassAttendanceNotFound { get; init; }
        public int ReceivedStudentId { get; private set; }
        public int ReceivedTeacherId { get; private set; }
        public int ReceivedClassSessionId { get; private set; }

        public Task<IReadOnlyList<StudentAttendanceHistoryItemResponse>> GetStudentAttendanceHistoryAsync(
            int studentId,
            CancellationToken cancellationToken)
        {
            ReceivedStudentId = studentId;
            return Task.FromResult<IReadOnlyList<StudentAttendanceHistoryItemResponse>>([]);
        }

        public Task<IReadOnlyList<TeacherClassAttendanceItemResponse>?> GetClassAttendanceForTeacherAsync(
            int classSessionId,
            int teacherId,
            CancellationToken cancellationToken)
        {
            ReceivedClassSessionId = classSessionId;
            ReceivedTeacherId = teacherId;
            return Task.FromResult<IReadOnlyList<TeacherClassAttendanceItemResponse>?>(
                ClassAttendanceNotFound ? null : []);
        }

        public Task<AttendanceResultCode> RegisterAttendanceAsync(
            int studentId,
            string qrToken,
            decimal userLatitude,
            decimal userLongitude,
            CancellationToken cancellationToken)
        {
            ReceivedStudentId = studentId;
            return Task.FromResult(result);
        }
    }

    [Theory]
    [InlineData(AttendanceResultCode.InvalidQr, StatusCodes.Status400BadRequest, "QR_INVALID")]
    [InlineData(AttendanceResultCode.QrExpired, StatusCodes.Status410Gone, "QR_EXPIRED")]
    [InlineData(AttendanceResultCode.ClassClosed, StatusCodes.Status409Conflict, "CLASS_CLOSED")]
    [InlineData(AttendanceResultCode.NotEnrolled, StatusCodes.Status403Forbidden, "NOT_ENROLLED")]
    [InlineData(AttendanceResultCode.OutsideClassTime, StatusCodes.Status409Conflict, "OUTSIDE_CLASS_TIME")]
    [InlineData(AttendanceResultCode.OutsideRadius, StatusCodes.Status400BadRequest, "OUTSIDE_RADIUS")]
    [InlineData(AttendanceResultCode.AlreadyRegistered, StatusCodes.Status409Conflict, "ALREADY_REGISTERED")]
    public async Task RegisterAttendanceAsync_ReturnsProblemDetailsWithStableCode(
        AttendanceResultCode serviceResult,
        int expectedStatus,
        string expectedCode)
    {
        var service = new FakeAttendanceService(serviceResult);
        var controller = CreateController(service);

        var result = await controller.RegisterAttendanceAsync(
            new RegisterAttendanceRequest { QrToken = "qr-token", Latitude = 1m, Longitude = 2m },
            CancellationToken.None);

        var response = Assert.IsType<ObjectResult>(result);
        var problem = Assert.IsType<ProblemDetails>(response.Value);
        Assert.Equal(expectedStatus, response.StatusCode);
        Assert.Equal(expectedCode, problem.Extensions["code"]);
        Assert.Equal(42, service.ReceivedStudentId);
    }

    [Fact]
    public async Task RegisterAttendanceAsync_WhenSuccessful_ReturnsRegisteredCode()
    {
        var controller = CreateController(new FakeAttendanceService(AttendanceResultCode.Registered));

        var result = await controller.RegisterAttendanceAsync(
            new RegisterAttendanceRequest { QrToken = "qr-token", Latitude = 1m, Longitude = 2m },
            CancellationToken.None);

        var response = Assert.IsType<OkObjectResult>(result);
        Assert.Equal("REGISTERED", response.Value!.GetType().GetProperty("code")!.GetValue(response.Value));
    }

    [Fact]
    public async Task GetMyHistory_UsesAuthenticatedStudentId()
    {
        var service = new FakeAttendanceService(AttendanceResultCode.Registered);
        var controller = CreateController(service);

        var result = await controller.GetMyHistory(CancellationToken.None);

        Assert.IsType<OkObjectResult>(result.Result);
        Assert.Equal(42, service.ReceivedStudentId);
    }

    [Fact]
    public async Task GetClassAttendance_UsesAuthenticatedTeacherAndClassIds()
    {
        var service = new FakeAttendanceService(AttendanceResultCode.Registered);
        var controller = CreateController(service);

        var result = await controller.GetClassAttendance(17, CancellationToken.None);

        Assert.IsType<OkObjectResult>(result.Result);
        Assert.Equal(42, service.ReceivedTeacherId);
        Assert.Equal(17, service.ReceivedClassSessionId);
    }

    [Fact]
    public async Task GetClassAttendance_WhenClassIsNotOwnedByTeacher_ReturnsNotFound()
    {
        var service = new FakeAttendanceService(AttendanceResultCode.Registered)
        {
            ClassAttendanceNotFound = true
        };
        var controller = CreateController(service);

        var result = await controller.GetClassAttendance(17, CancellationToken.None);

        Assert.IsType<NotFoundResult>(result.Result);
    }

    private static AttendanceController CreateController(IAttendanceService service)
    {
        var controller = new AttendanceController(service);
        var identity = new ClaimsIdentity([new Claim("sub", "42"), new Claim("role", "STUDENT")], "test");
        controller.ControllerContext = new ControllerContext
        {
            HttpContext = new DefaultHttpContext { User = new ClaimsPrincipal(identity) }
        };
        return controller;
    }
}
