require "test_helper"

class FakeStravaClientTest < ActiveSupport::TestCase
  test "registra os argumentos nomeados como um Hash no fim" do
    fake = FakeStravaClient.new
    time = Time.at(1_700_000_000)
    fake.activities("tok", after: time)
    assert_equal [ :activities, "tok", { after: time } ], fake.calls.last
  end

  test "registra chamadas sem argumentos nomeados" do
    fake = FakeStravaClient.new(details: { 5 => {} })
    fake.update_description("tok", 5, "oi")
    assert_equal [ :update_description, "tok", 5, "oi" ], fake.calls.last
    assert_equal "oi", fake.details[5]["description"]
  end
end
