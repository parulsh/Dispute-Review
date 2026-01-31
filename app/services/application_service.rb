class ApplicationService
  # Simple convention: ServiceClass.call(args) -> result
  def self.call(*args, **kwargs, &block)
    new(*args, **kwargs).call(&block)
  end

  Result = Struct.new(:success?, :value, :error, keyword_init: true)
end

