///|
fn main {
  let model = @shift.GaussianModel::new(0.0, 1.0, 0.05).unwrap()
  let results = @shift.execute_grid(
    @shift.plan_grid([0.01, 0.04, 0.1], [128], [0.1, 0.3, 0.5], 2, 42).unwrap(),
    @shift.NumericScenario::mean_shift(),
    model,
  ).unwrap()
  println("kind," + @shift.plan_result_csv_header())
  let mut best = results[0]
  for result in results {
    if result.experiment.f1() > best.experiment.f1() {
      best = result
    }
    println("grid," + @shift.format_plan_result(result))
  }
  println("best," + @shift.format_plan_result(best))
}
