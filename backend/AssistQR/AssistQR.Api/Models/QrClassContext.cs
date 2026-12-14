namespace AssistQR.Api.Models
{
    public class QrClassContext
    {
        public int ClassSessionId { get; set; }
        public int TeacherId { get; set; }
        public bool SubjectIsActive { get; set; }
        public int SubjectId { get; set; }
        public string Status { get; set; } = string.Empty;
        public DateOnly SessionDate { get; set; }
        public TimeOnly StartTime { get; set; }
        public TimeOnly EndTime { get; set; }
        public decimal Latitude { get; set; }
        public decimal Longitude { get; set; }
        public int AllowedRadiusMeters { get; set; }
        public bool QrActive { get; set; }
        public DateTime? QrExpiresAt { get; set; }
    }
}
