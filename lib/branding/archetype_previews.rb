# frozen_string_literal: true

require 'cgi'
require 'erb'
require 'tmpdir'
require 'terrapin'
require 'vips'

module Branding
  class ArchetypePreviews
    ARCHETYPES = %w(booster lurker oracle pollster replier).freeze
    PALETTES = {
      'booster' => { shadow: '#071522', base: '#133d56', primary: '#39cbd0', secondary: '#3e67d8', highlight: '#ffe5a1' }.freeze,
      'lurker' => { shadow: '#100d24', base: '#302654', primary: '#a58ae8', secondary: '#4564b8', highlight: '#edbdd8' }.freeze,
      'oracle' => { shadow: '#071e1b', base: '#175245', primary: '#b9e77a', secondary: '#28afa0', highlight: '#fff0b2' }.freeze,
      'pollster' => { shadow: '#291024', base: '#6a2c48', primary: '#ff9b86', secondary: '#ce588b', highlight: '#ffdd88' }.freeze,
      'replier' => { shadow: '#160f32', base: '#492b78', primary: '#d299fa', secondary: '#527fe4', highlight: '#91e0f7' }.freeze,
    }.freeze
    WIDTH = 1200
    HEIGHT = 630
    DIAMETER = 406

    attr_reader :year

    def initialize(year: Date.current.year, output_directory: Rails.root.join('app', 'javascript', 'images', 'archetypes', 'previews'))
      @year = Integer(year.to_s, 10)
      @output_directory = Pathname(output_directory)
    end

    def generate
      @output_directory.mkpath

      Dir.mktmpdir('archetype-previews') do |directory|
        ARCHETYPES.map do |archetype|
          render_background(Pathname(directory), archetype)
            .composite2(illustration(archetype), :over, x: (WIDTH - DIAMETER) / 2, y: (HEIGHT - DIAMETER) / 2)
            .jpegsave(@output_directory.join("#{archetype}.jpg").to_s, Q: 90, strip: true)

          @output_directory.join("#{archetype}.jpg")
        end
      end
    end

    private

    def render_background(directory, archetype)
      directory.join("#{archetype}.svg").write(
        ERB.new(Rails.root.join('lib', 'assets', 'archetype_preview.svg.erb').read).result_with_hash(year: year, palette: PALETTES.fetch(archetype))
      )
      directory.join('fonts.conf').write(<<~XML)
        <?xml version="1.0"?>
        <!DOCTYPE fontconfig SYSTEM "urn:fontconfig:fonts.dtd">
        <fontconfig>
          <dir>#{CGI.escapeHTML(Rails.root.join('app', 'javascript', 'fonts', 'silkscreen-wrapstodon').to_s)}</dir>
          <cachedir>#{CGI.escapeHTML(directory.to_s)}</cachedir>
        </fontconfig>
      XML

      Terrapin::CommandLine.new(
        'rsvg-convert',
        ':input --output :output',
        environment: {
          'FONTCONFIG_FILE' => directory.join('fonts.conf').to_s,
          'PANGOCAIRO_BACKEND' => 'fc',
        }
      ).run(input: directory.join("#{archetype}.svg"), output: directory.join("#{archetype}.png"))

      Vips::Image.new_from_file(directory.join("#{archetype}.png").to_s)
    end

    def illustration(archetype)
      Vips::Image
        .thumbnail(Rails.root.join('app', 'javascript', 'images', 'archetypes', "#{archetype}.png").to_s, DIAMETER, height: DIAMETER, crop: :centre)
        .colourspace(:srgb)
        .bandjoin(circle_mask)
    end

    def circle_mask
      @circle_mask ||= begin
        # Sample the mask to avoid jagged edge
        (Vips::Image.xyz(DIAMETER * 4, DIAMETER * 4)
          .subtract(((DIAMETER * 4) - 1) / 2.0)
          .math2_const(:pow, 2)
          .bandmean.linear(2, 0) <= (DIAMETER * 2)**2)
          .shrink(4, 4)
      end
    end
  end
end
