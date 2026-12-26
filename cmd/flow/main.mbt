///|
fn main {
  let observations = @env.args()
  let model = @shift.GaussianModel::new(0.0, 1.0, 0.25).unwrap()
  for capacity in [8, 32, 128] {
    let detector = @shift.Detector::new(
      @shift.Config::new(0.04, capacity, model).unwrap(),
    )
    for i in 2..<observations.length() {
      let x = @string.parse_double(observations[i][:]) catch {
        _ => abort("expected a standardized numeric observation")
      }
      let update = detector.update(x).unwrap()
      println("\{capacity},\{i - 2},\{update.change_probability()}")
    }
  }
}
