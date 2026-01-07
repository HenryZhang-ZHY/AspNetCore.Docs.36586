using Microsoft.AspNetCore.Mvc;

namespace ContentNegotiationProof.Controllers
{
    [ApiController]
    [Route("[controller]")]
    public class DataController : ControllerBase
    {
        [HttpGet]
        public IActionResult GetData()
        {
            var data = "Hello, World!";
            return Ok(data);
        }
    }
}
