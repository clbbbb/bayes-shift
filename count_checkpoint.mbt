///|
#derive(ToJson, FromJson)
priv struct CountState {
  version : Int32
  hazard : Double
  capacity : Int32
  shape : Double
  rate : Double
  step : Int32
  logs : Array[Double]
  totals : Array[Int32]
  samples : Array[Int32]
}

///|
/// Versioned, self-contained checkpoint. The original arrays never escape.
pub fn PoissonDetector::checkpoint(self : PoissonDetector) -> String {
  let c = self.config
  let s : CountState = {
    version: 1,
    hazard: c.hazard,
    capacity: c.max_run_length,
    shape: c.model.prior_shape,
    rate: c.model.prior_rate,
    step: self.step,
    logs: self.log_posterior,
    totals: self.totals,
    samples: self.observations,
  }
  @json.ToJson::to_json(s).stringify()
}

///|
/// Decode into a new detector so invalid checkpoints cannot mutate live state.
pub fn resume_counts(text : String) -> PoissonDetector? {
  let s : CountState = @json.from_json(@json.parse(text)) catch {
    _ => return None
  }
  if s.version != 1 || s.step < 0 || s.capacity < 2 {
    return None
  }
  let n = s.step.min(s.capacity - 1) + 1
  if s.logs.length() != n || s.samples.length() != n || s.totals.length() != n {
    return None
  }
  let mut mass = 0.0
  for i in 0..<n {
    if !finite(s.logs[i]) ||
      s.logs[i] > 0.0 ||
      s.samples[i] != (i + 1).min(s.step) ||
      s.totals[i] < 0 {
      return None
    }
    if i > 0 && s.totals[i] < s.totals[i - 1] {
      return None
    }
    mass += @math.exp(s.logs[i])
  }
  if (mass - 1.0).abs() > 1.0e-7 || (s.step == 0 && s.totals[0] != 0) {
    return None
  }
  if n > s.step && s.step > 0 && s.totals[n - 1] != s.totals[n - 2] {
    return None
  }
  guard PoissonModel::new(s.shape, s.rate) is Ok(model) else { return None }
  guard PoissonConfig::new(s.hazard, s.capacity, model) is Ok(config) else {
    return None
  }
  Some({
    config,
    step: s.step,
    log_posterior: s.logs,
    totals: s.totals,
    observations: s.samples,
  })
}

///|
test "checkpoint survives growth and truncation" {
  let d = PoissonDetector::new(
    PoissonConfig::new(0.05, 8, PoissonModel::new(1.0, 1.0).unwrap()).unwrap(),
  )
  for i in 0..<100 {
    let restored = resume_counts(d.checkpoint()).unwrap()
    let k = i * i % 31
    let a = d.update(k).unwrap()
    let b = restored.update(k).unwrap()
    assert_eq(a.most_likely_run_length, b.most_likely_run_length)
    assert_true((a.change_probability - b.change_probability).abs() < 1.0e-12)
    assert_eq(restored.steps(), d.steps())
  }
  assert_true(resume_counts("{}") is None)
  assert_true(resume_counts("bad") is None)
}

///|
test "extreme counts refuse overflow without corrupting state" {
  let d = PoissonDetector::new(
    PoissonConfig::new(0.05, 8, PoissonModel::new(1.0, 1.0).unwrap()).unwrap(),
  )
  d.update(1500000000).unwrap() |> ignore
  let before = d.checkpoint()
  assert_true(d.update(1500000000) is Err(_))
  assert_eq(d.checkpoint(), before)
}

///|
test "log1mexp stays finite near zero and at branch boundary" {
  for
    x in [
      -1.0e-200, -1.0e-50, -1.0e-18, -1.0e-10, -0.6931471805599453, -0.6931471805599454,
      -800.0,
    ] {
    let y = log1mexp(x).unwrap()
    assert_true(finite(y) && y <= 0.0)
    assert_true((@math.exp(y) + @math.exp(x) - 1.0).abs() < 1.0e-13)
    if x > -1.0e-15 {
      assert_true((y - @math.ln(-x)).abs() < 1.0e-12)
    }
  }
}
