namespace AssistQR.Api.DTOs.ClassSession
{
    public class UpdateClassRequest
    {
        [System.ComponentModel.DataAnnotations.Required]
        [System.ComponentModel.DataAnnotations.StringLength(150, MinimumLength = 1)]
        public string ClassName { get; set; } = string.Empty;
        public TimeOnly StartTime { get; set; }
        public TimeOnly EndTime { get; set; }
        public DateOnly SessionDate { get; set; }
        [System.ComponentModel.DataAnnotations.Range(typeof(decimal), "-90", "90")]
        public decimal Latitude { get; set; }
        [System.ComponentModel.DataAnnotations.Range(typeof(decimal), "-180", "180")]
        public decimal Longitude { get; set; }
        [System.ComponentModel.DataAnnotations.Range(1, int.MaxValue)]
        public int AllowedRadiusMeters { get; set; }
    }
}
