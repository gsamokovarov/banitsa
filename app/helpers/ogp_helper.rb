module OgpHelper
  OGP_IMAGE_SIZE = 1200
  OGP_IMAGE_VARIANT = {
    resize_to_limit: [OGP_IMAGE_SIZE, OGP_IMAGE_SIZE],
    format: :jpg,
    saver: { quality: 85, background: 255 }
  }

  OgpImage = Data.define(:url, :type, :width, :height)

  def ogp_image(*attachments)
    attachment = attachments.find(&:attached?)
    return unless attachment
    return OgpImage.new(rails_storage_proxy_url(attachment), attachment.content_type, nil, nil) unless attachment.variable?

    width, height = attachment.metadata.values_at("width", "height")
    scale = [OGP_IMAGE_SIZE.fdiv([width, height].compact.max || OGP_IMAGE_SIZE), 1].min

    OgpImage.new(
      rails_blob_representation_proxy_url(
        attachment.blob.signed_id,
        attachment.variant(**OGP_IMAGE_VARIANT).variation.key,
        "#{attachment.filename.base.parameterize}.jpg"
      ),
      "image/jpeg",
      width && (width * scale).round,
      height && (height * scale).round
    )
  end

  def static_ogp_image(name, width, height)
    OgpImage.new(image_url(name), "image/png", width, height)
  end

  def banner_ogp_image(vibe = Current.vibe?)
    static_ogp_image(vibe ? "vibe_banner.png" : "banner.png", 1640, 923)
  end
end
