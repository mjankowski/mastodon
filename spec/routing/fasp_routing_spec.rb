# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'FASP routes' do
  describe '#api_fasp_root_url' do
    it 'generates url for base fasp area' do
      expect(api_fasp_root_url(host: 'example.com'))
        .to eq('http://example.com/api/fasp')
    end
  end
end
