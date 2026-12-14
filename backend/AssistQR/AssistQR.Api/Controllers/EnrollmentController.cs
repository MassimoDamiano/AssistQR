using System.Security.Claims;
using AssistQR.Api.DTOs.Enrollment;
using AssistQR.Api.Models;
using AssistQR.Api.Services.Interfaces;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace AssistQR.Api.Controllers;

[ApiController]
[Route("api/v1/enrollments")]
[Authorize(Roles = "STUDENT")]
public sealed class EnrollmentController : ControllerBase
{
    private readonly IEnrollmentService _enrollmentService;

    public EnrollmentController(IEnrollmentService enrollmentService) => _enrollmentService = enrollmentService;

    [HttpGet("available-subjects")]
    public async Task<ActionResult<IReadOnlyList<EnrollmentSubjectResponse>>> GetAvailableSubjects(CancellationToken cancellationToken)
    {
        if (!TryGetStudentId(out var studentId)) return Unauthorized();
        return Ok(await _enrollmentService.GetAvailableSubjectsAsync(studentId, cancellationToken));
    }

    [HttpGet("mine")]
    public async Task<ActionResult<IReadOnlyList<EnrollmentSubjectResponse>>> GetMySubjects(CancellationToken cancellationToken)
    {
        if (!TryGetStudentId(out var studentId)) return Unauthorized();
        return Ok(await _enrollmentService.GetMySubjectsAsync(studentId, cancellationToken));
    }

    [HttpPost("{subjectId:int}")]
    public async Task<IActionResult> Enroll(int subjectId, CancellationToken cancellationToken)
    {
        if (!TryGetStudentId(out var studentId)) return Unauthorized();

        var result = await _enrollmentService.EnrollAsync(studentId, subjectId, cancellationToken);
        return result switch
        {
            EnrollmentResult.Created => StatusCode(StatusCodes.Status201Created),
            EnrollmentResult.AlreadyEnrolled => Conflict("The student is already enrolled in this subject."),
            EnrollmentResult.SubjectUnavailable => NotFound("Subject not found or inactive."),
            EnrollmentResult.StudentUnavailable => Forbid(),
            _ => StatusCode(StatusCodes.Status500InternalServerError)
        };
    }

    private bool TryGetStudentId(out int studentId) => int.TryParse(User.FindFirstValue("sub"), out studentId) && studentId > 0;
}
