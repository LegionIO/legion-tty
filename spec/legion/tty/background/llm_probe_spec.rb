# frozen_string_literal: true

require 'spec_helper'
require 'legion/tty/background/llm_probe'

RSpec.describe Legion::TTY::Background::LlmProbe do
  subject(:probe) { described_class.new }

  describe '#initialize' do
    it 'accepts a logger keyword arg' do
      logger = double('logger')
      instance = described_class.new(logger: logger)
      expect(instance).to be_a(described_class)
    end

    it 'accepts a wait_queue keyword arg' do
      q = Queue.new
      instance = described_class.new(wait_queue: q)
      expect(instance).to be_a(described_class)
    end

    it 'defaults wait_queue to nil' do
      instance = described_class.new
      expect(instance.instance_variable_get(:@wait_queue)).to be_nil
    end
  end

  describe '#run_async' do
    let(:queue) { Queue.new }

    it 'pushes a result hash onto the queue' do
      allow(probe).to receive(:probe_providers).and_return({ providers: [] })
      probe.run_async(queue)
      result = queue.pop
      expect(result).to have_key(:data)
    end

    it 'pushes an error hash when probe_providers raises' do
      allow(probe).to receive(:probe_providers).and_raise(StandardError, 'boom')
      probe.run_async(queue)
      result = queue.pop
      expect(result[:data]).to include(providers: [], error: 'boom')
    end

    context 'with a wait_queue' do
      let(:wait_queue) { Queue.new }
      subject(:probe_with_wait) { described_class.new(wait_queue: wait_queue) }

      it 'waits until the wait_queue is non-empty before probing' do
        call_order = []
        allow(probe_with_wait).to receive(:probe_providers) do
          call_order << :probe
          { providers: [] }
        end

        thread = probe_with_wait.run_async(queue)
        sleep 0.05
        call_order << :bootstrap_done
        wait_queue.push({ type: :bootstrap_complete })
        thread.join(2)

        expect(call_order).to eq(%i[bootstrap_done probe])
      end
    end
  end

  describe '#ping_provider' do
    before do
      stub_const('Legion::LLM', Module.new do
        def self.chat(**); end
        def self.settings; end
      end)
      stub_const('Legion::LLM::Errors::NoLaneAvailable', Class.new(StandardError))
      allow(Legion::LLM).to receive(:chat).and_return(double('response', routing: { model: 'selected-model' }))
    end

    it 'reports the model selected by canonical routing' do
      result = probe.send(:ping_provider, :claude)
      expect(result[:status]).to eq(:ok)
      expect(result[:name]).to eq(:claude)
      expect(result[:model]).to eq('selected-model')
    end

    it 'passes only the diagnostic provider constraint to public canonical chat' do
      probe.send(:ping_provider, :claude)
      expect(Legion::LLM).to have_received(:chat).with(
        messages: [{ role: 'user', content: 'Respond with only: pong' }],
        provider: :claude
      )
    end

    it 'returns :configured without another send when canonical routing has no lane' do
      allow(Legion::LLM).to receive(:chat).and_raise(Legion::LLM::Errors::NoLaneAvailable, 'no lane available')
      result = probe.send(:ping_provider, :foundry)
      expect(result[:status]).to eq(:configured)
      expect(result[:model]).to be_nil
      expect(result[:error]).to eq('no lane available')
      expect(Legion::LLM).to have_received(:chat).once
    end

    it 'includes latency_ms in all outcomes' do
      allow(Legion::LLM).to receive(:chat).and_raise(StandardError, 'err')
      result = probe.send(:ping_provider, :xai)
      expect(result).to have_key(:latency_ms)
    end

    it 'ignores a configured default model when probing enabled providers' do
      allow(Legion::LLM).to receive(:settings).and_return(
        providers: { claude: { enabled: true, default_model: 'unsolicited-model' } }
      )
      probe.send(:collect_provider_results)
      expect(Legion::LLM).to have_received(:chat).with(
        messages: [{ role: 'user', content: 'Respond with only: pong' }], provider: :claude
      )
    end
  end
end
