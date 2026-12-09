require "github/markup/markdown"
require "github/markup/rdoc"
require "shellwords"

GitHub::Markup.markup_impl(::GitHub::Markups::MARKUP_MARKDOWN, ::GitHub::Markup::Markdown.new)

GitHub::Markup.markup(::GitHub::Markups::MARKUP_TEXTILE, :redcloth, /textile/, ["Textile"]) do |filename, content, options: {}|
  RedCloth.new(content).to_html
end

GitHub::Markup.markup_impl(::GitHub::Markups::MARKUP_RDOC, GitHub::Markup::RDoc.new)

GitHub::Markup.markup(::GitHub::Markups::MARKUP_ORG, 'org-ruby', /org/, ["Org"]) do |filename, content, options: {}|
  Orgmode::Parser.new(content, {
                        :allow_include_files => false,
                        :skip_syntax_highlight => true
                      }).to_html
end

GitHub::Markup.markup(::GitHub::Markups::MARKUP_CREOLE, :creole, /creole/, ["Creole"]) do |filename, content, options: {}|
  Creole.creolize(content)
end

GitHub::Markup.markup(::GitHub::Markups::MARKUP_MEDIAWIKI, :wikicloth, /mediawiki|wiki/, ["MediaWiki"]) do |filename, content, options: {}|
  wikicloth = WikiCloth::WikiCloth.new(:data => content)
  WikiCloth::WikiBuffer::HTMLElement::ESCAPED_TAGS << 'tt' unless WikiCloth::WikiBuffer::HTMLElement::ESCAPED_TAGS.include?('tt')
  wikicloth.to_html(:noedit => true)
end

GitHub::Markup.markup(::GitHub::Markups::MARKUP_ASCIIDOC, :asciidoctor, /adoc|asc(iidoc)?/, ["AsciiDoc"]) do |filename, content, options: {}|
  attributes = {
    'showtitle' => '@',
    'idprefix' => '',
    'idseparator' => '-',
    'sectanchors' => nil,
    'env' => 'github',
    'env-github' => '',
    'source-highlighter' => 'html-pipeline'
  }
  if filename
    attributes['docname']       = File.basename(filename, (extname = File.extname(filename)))
    attributes['docfilesuffix'] = attributes['outfilesuffix'] = extname
  else
    attributes['outfilesuffix'] = '.adoc'
  end
  Asciidoctor::Compliance.unique_id_start_index = 1
  extensions = Asciidoctor::Extensions.create do
    # Render [mermaid] listing and literal blocks as source blocks, i.e. <pre lang="mermaid"><code>...</code></pre>
    block :mermaid do
      on_context :listing, :literal
      parse_content_as :raw
      process do |parent, reader, attrs|
        attrs = attrs.merge('style' => 'source', 'language' => 'mermaid')
        create_listing_block parent, reader.lines, attrs
      end
    end
  end
  Asciidoctor.convert(content, :safe => :secure, :attributes => attributes, :extension_registry => extensions)
end

GitHub::Markup.command(
  ::GitHub::Markups::MARKUP_RST,
  "python3 #{Shellwords.escape(File.dirname(__FILE__))}/commands/rest2html",
  /re?st(\.txt)?/,
  ["reStructuredText"],
  "restructuredtext"
)

GitHub::Markup.command(::GitHub::Markups::MARKUP_POD6, :pod62html, /pod6/, ["Pod 6"], "pod6")
GitHub::Markup.command(::GitHub::Markups::MARKUP_POD, :pod2html, /pod/, ["Pod"], "pod")
