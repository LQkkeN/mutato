module Fixture
  # Loaded by the first test that names it.
  class Late
    def called(a) = a + 6

    def ignored(a) = a - 6
  end
end
