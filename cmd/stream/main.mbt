///|
extern "js" fn consume(callback : (String) -> Bool) -> Unit =
  #| callback => {
  #|   const lines = require("node:readline").createInterface({input:process.stdin, crlfDelay:Infinity});
  #|   let index = 0, failed = false;
  #|   lines.on("line", line => {
  #|     if (failed) return;
  #|     index++;
  #|     if (!callback(line.trim())) {
  #|       failed = true;
  #|       console.error("Invalid observation on line " + index);
  #|       process.exitCode = 2;
  #|       lines.close();
  #|       process.stdin.pause();
  #|     }
  #|   });
  #| }

///|
fn main {
  let args = @env.args()
  let mode = if args.length() > 2 { args[2] } else { "gaussian" }
  if args.length() > 3 || (mode != "count" && mode != "gaussian") {
    abort("expected gaussian or count")
  }
  let g = @shift.Detector::new(
    @shift.Config::new(
      0.04,
      128,
      @shift.GaussianModel::new(0.0, 1.0, 0.25).unwrap(),
    ).unwrap(),
  )
  let p = @shift.PoissonDetector::new(
    @shift.PoissonConfig::new(
      0.04,
      128,
      @shift.PoissonModel::new(1.0, 1.0).unwrap(),
    ).unwrap(),
  )
  println("step,change_probability,map_run_length")
  consume(line => {
    if mode == "count" {
      let x = @string.parse_int(line[:]) catch { _ => return false }
      guard p.update(x) is Ok(u) else { return false }
      println("\{u.step},\{u.change_probability},\{u.most_likely_run_length}")
    } else {
      let x = @string.parse_double(line[:]) catch { _ => return false }
      guard g.update(x) is Ok(u) else { return false }
      println("\{u.step},\{u.change_probability},\{u.most_likely_run_length}")
    }
    true
  })
}
