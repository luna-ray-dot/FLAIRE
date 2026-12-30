using System.Diagnostics;
using Microsoft.AspNetCore.Mvc;
using Newtonsoft.Json;

namespace Demo.Controllers;

[ApiController]
[Route("api/[controller]")]
public class ReportController : ControllerBase
{
    [HttpGet("list")]
    public IActionResult List([FromQuery] string name)
    {
        return Ok(JsonConvert.SerializeObject((name ?? string.Empty).Trim()));
    }

    [HttpGet("health")]
    public IActionResult Health() => Ok("ok");
}
