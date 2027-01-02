# frozen_string_literal: true

require 'spec_helper'
require 'legion/tty/screens/chat'

RSpec.describe Legion::TTY::Screens::Chat, 'model switching' do
  let(:output) { StringIO.new }
  let(:reader) { double('reader', read_line: nil) }
  let(:input_bar) { Legion::TTY::Components::InputBar.new(name: 'Test', reader: reader) }
  let(:app) do
    instance_double('Legion::TTY::App',
                    config: { provider: 'claude' },
                    llm_chat: nil,
                    screen_manager: double('sm', overlay: nil, push: nil, pop: nil, dismiss_overlay: nil,
                                                 show_overlay: nil),
                    hotkeys: double('hk', list: []),
                    respond_to?: true)
  end

  before do
    allow(app).to receive(:respond_to?).with(:config).and_return(true)
    allow(app).to receive(:respond_to?).with(:llm_chat).and_return(true)
    allow(app).to receive(:respond_to?).with(:screen_manager).and_return(true)
    allow(app).to receive(:respond_to?).with(:hotkeys).and_return(true)
    allow(app).to receive(:respond_to?).with(:toggle_dashboard).and_return(false)
  end

  describe '#handle_slash_command with /model' do
    it 'shows current model with no argument' do
      chat = described_class.new(app, output: output, input_bar: input_bar)
      result = chat.handle_slash_command('/model')
      expect(result).to eq(:handled)
      expect(chat.message_stream.messages.last[:content]).to include('Current model')
    end

    it 'attempts model switch with argument' do
      llm_chat = double('llm_chat', respond_to?: true, with_model: nil, model: 'test-model')
      allow(llm_chat).to receive(:respond_to?).with(:with_model).and_return(true)
      allow(llm_chat).to receive(:respond_to?).with(:model).and_return(true)
      allow(llm_chat).to receive(:respond_to?).with(:with_instructions).and_return(false)
      allow(app).to receive(:llm_chat).and_return(llm_chat)

      chat = described_class.new(app, output: output, input_bar: input_bar)
      result = chat.handle_slash_command('/model test-model')
      expect(result).to eq(:handled)
    end

    it 'sets model preference and confirms with a message' do
      chat = described_class.new(app, output: output, input_bar: input_bar)
      result = chat.handle_slash_command('/model claude-opus-4')
      expect(result).to eq(:handled)
      expect(chat.message_stream.messages.last[:content]).to include('claude-opus-4')
    end
  end

  describe '#open_model_picker' do
    let(:chat) { described_class.new(app, output: output, input_bar: input_bar) }
    let(:selection) { { provider: 'selected-provider', model: nil } }
    let(:picker) { instance_double(Legion::TTY::Components::ModelPicker, select_with_prompt: selection) }

    before do
      require 'legion/tty/components/model_picker'
      allow(Legion::TTY::Components::ModelPicker).to receive(:new).and_return(picker)
      allow(app).to receive(:with_cooked_mode).and_yield
    end

    it 'preserves a selected provider without inventing a model' do
      chat.send(:open_model_picker)
      expect(chat.instance_variable_get(:@preferred_model)).to be_nil
      expect(chat.instance_variable_get(:@preferred_provider)).to eq('selected-provider')
    end

    it 'preserves an explicitly selected model and provider' do
      selection[:model] = 'user-selected-model'
      chat.send(:open_model_picker)
      expect(chat.instance_variable_get(:@preferred_model)).to eq('user-selected-model')
      expect(chat.instance_variable_get(:@preferred_provider)).to eq('selected-provider')
    end

    it 'clears a provider filter when a new literal model is entered' do
      chat.send(:open_model_picker)
      chat.handle_slash_command('/model another-model')
      expect(chat.instance_variable_get(:@preferred_model)).to eq('another-model')
      expect(chat.instance_variable_get(:@preferred_provider)).to be_nil
    end
  end
end
