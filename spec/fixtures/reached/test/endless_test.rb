require 'minitest/autorun'
require_relative '../lib/endless'

class EndlessTest < Minitest::Test
  def setup
    @endless = Fixture::Endless.new
  end

  def test_adds = assert_equal(3, @endless.one_line(2, 1))
  def test_subtracts = assert_equal(1, @endless.two_lines(2, 1))
  def test_multiplies = assert_equal(6, @endless.long_header(2, 3))
  def test_divides = assert_equal(2, Fixture::Endless.of_the_class(4))
  def test_calls_a_private_one = assert_equal(24, @endless.reveal(1))
  def test_takes_the_first_branch_only = assert_equal(7, @endless.branches(2))
  def test_maps = assert_equal([10], @endless.block([1]))
  def test_maps_on_one_line = assert_equal([1], @endless.inline_block([10]))
  def test_fills_a_heredoc = assert_equal("16\n", @endless.heredoc(2))
  def test_runs_what_loading_defined = assert_equal(8, @endless.later(2))
  def test_loads_a_file_late = assert_kind_of(Object, Fixture::Late.new)
  def test_calls_into_it = assert_equal(7, Fixture::Late.new.called(1))
end
