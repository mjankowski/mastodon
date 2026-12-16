# frozen_string_literal: true

require 'rails_helper'
require Rails.root.join('lib', 'branding', 'archetype_previews')

RSpec.describe Branding::ArchetypePreviews do
  describe '#year' do
    it 'defaults to the current year' do
      travel_to Time.zone.local(2028, 12, 1) do
        expect(described_class.new.year).to eq(2028)
      end
    end

    it 'accepts a year from a rake argument' do
      expect(described_class.new(year: '2025').year).to eq(2025)
    end

    it 'rejects an invalid year' do
      expect { described_class.new(year: 'not-a-year') }.to raise_error(ArgumentError)
    end
  end

  describe '#generate' do
    subject(:generator) { described_class.new(year: 2026, output_directory: output_directory) }

    let(:output_directory) { Pathname(Dir.mktmpdir('archetype-preview-spec')).join('previews') }
    let(:preview) { Vips::Image.new_from_file(output_directory.join('booster.jpg').to_s) }

    after do
      FileUtils.remove_entry(output_directory.parent)
    end

    it 'creates only the five named archetype JPEGs' do
      expect(generator.generate.map { |path| path.basename.to_s })
        .to contain_exactly('booster.jpg', 'lurker.jpg', 'oracle.jpg', 'pollster.jpg', 'replier.jpg')
      expect(output_directory.children.size).to eq(5)
    end

    it 'creates 1200 by 630 JPEGs' do
      generator.generate

      expect([preview.width, preview.height, preview.get('vips-loader')]).to eq([1200, 630, 'jpegload'])
    end

    it 'gives each archetype a distinct background palette' do
      expect(generator.generate.map { |path| Vips::Image.new_from_file(path.to_s).getpoint(20, 20) }.uniq.size)
        .to eq(5)
    end
  end
end
