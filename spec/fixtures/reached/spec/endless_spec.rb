require_relative '../lib/endless'

RSpec.describe Fixture::Endless do
  subject(:endless) { described_class.new }

  it('adds') { expect(endless.one_line(2, 1)).to eq(3) }
  it('subtracts') { expect(endless.two_lines(2, 1)).to eq(1) }
  it('multiplies') { expect(endless.long_header(2, 3)).to eq(6) }
  it('divides') { expect(described_class.of_the_class(4)).to eq(2) }
  it('calls a private one') { expect(endless.reveal(1)).to eq(24) }
  it('takes the first branch only') { expect(endless.branches(2)).to eq(7) }
  it('maps') { expect(endless.block([1])).to eq([10]) }
  it('maps on one line') { expect(endless.inline_block([10])).to eq([1]) }
  it('fills a heredoc') { expect(endless.heredoc(2)).to eq("16\n") }
  it('runs what loading defined') { expect(endless.later(2)).to eq(8) }
  it('loads a file late') { expect(Fixture::Late.new).to be_a(Object) }
  it('calls into it') { expect(Fixture::Late.new.called(1)).to eq(7) }
end
