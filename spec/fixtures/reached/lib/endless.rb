module Fixture
  autoload :Late, File.expand_path('late.rb', __dir__)

  # Ruby gives an endless method's body no line event of its own.
  class Endless
    def one_line(a, b) = a + b

    def two_lines(a, b) =
      a - b

    def long_header(
      a,
      b
    ) = a * b

    def self.of_the_class(a) = a / 2

    private def hidden(a) = a + 7
    def reveal(a) = hidden(a) * 3

    def branches(a) =
      if a > 1
        a + 5
      else
        a - 5
      end

    def block(list) = list.map do |x|
      x + 9
    end

    def inline_block(list) = list.map { |x| x - 9 }

    def heredoc(a) = <<~TEXT
      #{a * 8}
    TEXT

    def never(a) = a + 4

    def self.while_loading(a) = a - 4
    LIMIT = while_loading(10)

    def self.define_later = define_method(:later) { |a| a * 4 }
    define_later
  end
end
