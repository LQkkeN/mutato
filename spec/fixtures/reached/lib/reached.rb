module Fixture
  # A test runs every line here, but Ruby reports them in odd places or not at all.
  class Reached
    def heredoc(x)
      text = <<~TEXT
        #{x + 1}
      TEXT
      text.strip
    end

    def heredoc_in_block(list)
      list.map do |x|
        <<~TEXT
          #{x * 2}
        TEXT
      end
    end

    def heredoc_before_block(x)
      <<~TEXT.lines.map { |line| line.strip + "!" }
        #{x}
      TEXT
    end

    def ternary(x)
      x > 2 ?
        x + 3 :
        x - 4
    end

    def ternary_with_block(x)
      x > 2 ?
        x :
        [x].sum do |item|
          item + 5
        end
    end
  end
end
