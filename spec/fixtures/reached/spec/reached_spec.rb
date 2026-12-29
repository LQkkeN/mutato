require_relative '../lib/reached'

RSpec.describe Fixture::Reached do
  subject(:reached) { described_class.new }

  it('fills a heredoc') { expect(reached.heredoc(1)).to eq('2') }
  it('fills one in a block') { expect(reached.heredoc_in_block([2])).to eq(["4\n"]) }
  it('fills one before a block') { expect(reached.heredoc_before_block(1)).to eq(['1!']) }
  it('takes the first arm') { expect(reached.ternary(5)).to eq(8) }
  it('takes the second arm') { expect(reached.ternary(0)).to eq(-4) }
  it('takes an arm with a block') { expect(reached.ternary_with_block(1)).to eq(6) }
end
