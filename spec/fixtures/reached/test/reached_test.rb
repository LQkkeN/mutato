require 'minitest/autorun'
require_relative '../lib/reached'

class ReachedTest < Minitest::Test
  def setup
    @reached = Fixture::Reached.new
  end

  def test_fills_a_heredoc = assert_equal('2', @reached.heredoc(1))
  def test_fills_one_in_a_block = assert_equal(["4\n"], @reached.heredoc_in_block([2]))
  def test_fills_one_before_a_block = assert_equal(['1!'], @reached.heredoc_before_block(1))
  def test_takes_the_first_arm = assert_equal(8, @reached.ternary(5))
  def test_takes_the_second_arm = assert_equal(-4, @reached.ternary(0))
  def test_takes_an_arm_with_a_block = assert_equal(6, @reached.ternary_with_block(1))
end
