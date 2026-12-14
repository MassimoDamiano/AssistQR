using AssistQR.Api.DTOs.ClassSession;
using AssistQR.Api.Services.Interfaces;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using System.Security.Claims;




namespace AssistQR.Api.Controllers

{
    [ApiController]

    [Route("api/v1/classes")]
    public class ClassController : ControllerBase
    {
        private readonly IClassService _classService;

        public ClassController(IClassService classService)
        {
            _classService = classService;
        }

        [HttpPost()]
        [Authorize(Roles = "TEACHER")]
        public async Task<ActionResult<ClassResponse>> CreateClass([FromBody] CreateClassRequest request,
            CancellationToken cancellationToken)
        {
            var subjectClaim = User.FindFirstValue("sub");

            if (!int.TryParse(subjectClaim, out var userId) || userId <= 0)
            {
                return Unauthorized();
            }

            try
            {
                var classResponse = await _classService.CreateAsync(request, userId, cancellationToken);
                return StatusCode(StatusCodes.Status201Created, classResponse);
            }
            catch (KeyNotFoundException)
            {
                return NotFound("Subject not found.");

            }
            catch (UnauthorizedAccessException)
            {
                return Forbid();
            }
            catch (InvalidOperationException)
            {
                return Conflict("Cannot create a class for an inactive subject.");
            }
            catch (ArgumentException exception)
            {
                return BadRequest(exception.Message);
            }




        }



        [HttpGet()]
        [Authorize(Roles = "TEACHER")]

        public async Task<ActionResult<IReadOnlyList<TeacherClassSummaryResponse>>> GetTeacherClassSummaries(CancellationToken cancellationToken)
        {
            var subjectClaim = User.FindFirstValue("sub");
            if (!int.TryParse(subjectClaim, out var userId) || userId <= 0)
            {
                return Unauthorized();
            }
            var summaries = await _classService.GetTeacherClassSummariesAsync(userId, cancellationToken);
            return Ok(summaries);

        }

        [HttpPost("{classSessionId:int}/qr")]
        [Authorize(Roles = "TEACHER")]
        public async Task<ActionResult<QrClassResponse>> GenerateQr(
            int classSessionId,
            [FromBody] GenerateQrRequest request,
            CancellationToken cancellationToken)
        {
            var userIdClaim = User.FindFirstValue("sub");
            if (!int.TryParse(userIdClaim, out var teacherId) || teacherId <= 0)
            {
                return Unauthorized();
            }

            try
            {
                var response = await _classService.CreateQrClassAsync(
                    classSessionId,
                    teacherId,
                    request,
                    cancellationToken);
                return Ok(response);
            }
            catch (KeyNotFoundException)
            {
                return NotFound("Class session not found.");
            }
            catch (UnauthorizedAccessException)
            {
                return Forbid();
            }
            catch (InvalidOperationException exception)
            {
                return Conflict(exception.Message);
            }
            catch (ArgumentException exception)
            {
                return BadRequest(exception.Message);
            }
        }

        [HttpPut("{classSessionId:int}")]
        [Authorize(Roles = "TEACHER")]
        public async Task<ActionResult<ClassResponse>> UpdateClassSession(
            int classSessionId,
            [FromBody] UpdateClassRequest request,
            CancellationToken cancellationToken)
        {
            var userIdClaim = User.FindFirstValue("sub");
            if (!int.TryParse(userIdClaim, out var teacherId) || teacherId <= 0)
            {
                return Unauthorized();
            }

            try
            {
                var response = await _classService.UpdateClassSessionAsync(
                    classSessionId,
                    request,
                    teacherId,
                    cancellationToken);
                return Ok(response);
            }
            catch (KeyNotFoundException)
            {
                return NotFound("Class session or subject not found.");
            }
            catch (UnauthorizedAccessException)
            {
                return Forbid();
            }
            catch (InvalidOperationException exception)
            {
                return Conflict(exception.Message);
            }
            catch (ArgumentException exception)
            {
                return BadRequest(exception.Message);
            }
        }

        [HttpDelete("{classSessionId:int}")]
        [Authorize(Roles = "TEACHER")]
        public async Task<ActionResult> DeleteClassSession(
            int classSessionId,
            CancellationToken cancellationToken)
        {
            var userIdClaim = User.FindFirstValue("sub");
            if (!int.TryParse(userIdClaim, out var teacherId) || teacherId <= 0)
            {
                return Unauthorized();
            }

            try
            {
                await _classService.DeleteClassSessionAsync(
                    classSessionId,
                    teacherId,
                    cancellationToken);
                            

                return NoContent();
            }
            catch (KeyNotFoundException)
            {
                return NotFound("Class session not found.");
            }
            catch (UnauthorizedAccessException)
            {
                return Forbid();
            }
            catch (InvalidOperationException exception)
            {
                return Conflict(exception.Message);
            }
        }

        [HttpPost("{classSessionId:int}/close")]
        [Authorize(Roles = "TEACHER")]
        public async Task<IActionResult> CloseClassSession(
            int classSessionId,
            CancellationToken cancellationToken)
        {
            var userIdClaim = User.FindFirstValue("sub");
            if (!int.TryParse(userIdClaim, out var teacherId) || teacherId <= 0)
            {
                return Unauthorized();
            }

            try
            {
                await _classService.CloseClassSessionAsync(classSessionId, teacherId, cancellationToken);
                return NoContent();
            }
            catch (KeyNotFoundException)
            {
                return NotFound("Class session not found.");
            }
            catch (UnauthorizedAccessException)
            {
                return Forbid();
            }
            catch (InvalidOperationException exception)
            {
                return Conflict(exception.Message);
            }
            catch (ArgumentOutOfRangeException exception)
            {
                return BadRequest(exception.Message);
            }
        }


    }
}
